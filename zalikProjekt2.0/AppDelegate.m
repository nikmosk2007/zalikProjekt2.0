#import "AppDelegate.h"
#import "DatabaseHelper.h"

@interface AppDelegate ()

@property (strong) IBOutlet NSWindow *window;
@property (nonatomic, strong) DatabaseHelper *dbHelper;
@property (nonatomic, strong) NSArray<NSDictionary *> *items;
@property (nonatomic, strong) NSTableView *tableView;

@end

@implementation AppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)aNotification {
    self.dbHelper = [[DatabaseHelper alloc] init];
    self.items = [NSArray array];

    [self setupUI];
    [self reloadData];
}

- (void)setupUI {
    self.window.title = @"Cinema ta serialy";
    [self.window setContentSize:NSMakeSize(720, 480)];

    NSView *contentView = self.window.contentView;

    // 1. Таблиця в ScrollView
    NSScrollView *scrollView = [[NSScrollView alloc] initWithFrame:NSMakeRect(20, 60, contentView.bounds.size.width - 40, contentView.bounds.size.height - 80)];
    scrollView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    scrollView.hasVerticalScroller = YES;
    scrollView.borderType = NSBezelBorder;

    self.tableView = [[NSTableView alloc] initWithFrame:scrollView.bounds];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.doubleAction = @selector(editSelectedRow:);
    self.tableView.target = self;
    self.tableView.usesAlternatingRowBackgroundColors = YES;

    [self addColumnWithId:@"id" title:@"ID" width:50];
    [self addColumnWithId:@"title" title:@"Назва фільму / серіалу" width:260];
    [self addColumnWithId:@"author" title:@"Студія / Автор" width:220];
    [self addColumnWithId:@"episodes" title:@"Епізоди" width:100];

    scrollView.documentView = self.tableView;
    [contentView addSubview:scrollView];

    // 2. Панель кнопок знизу
    NSButton *addButton = [NSButton buttonWithTitle:@"Додати" target:self action:@selector(addClicked:)];
    addButton.frame = NSMakeRect(20, 18, 100, 30);
    [contentView addSubview:addButton];

    NSButton *editButton = [NSButton buttonWithTitle:@"Редагувати" target:self action:@selector(editSelectedRow:)];
    editButton.frame = NSMakeRect(130, 18, 110, 30);
    [contentView addSubview:editButton];

    NSButton *deleteButton = [NSButton buttonWithTitle:@"Видалити" target:self action:@selector(deleteClicked:)];
    deleteButton.frame = NSMakeRect(250, 18, 100, 30);
    [contentView addSubview:deleteButton];

    NSButton *deleteAllButton = [NSButton buttonWithTitle:@"Видалити все" target:self action:@selector(deleteAllClicked:)];
    deleteAllButton.frame = NSMakeRect(contentView.bounds.size.width - 140, 18, 120, 30);
    deleteAllButton.autoresizingMask = NSViewMinXMargin;
    [contentView addSubview:deleteAllButton];
}

- (void)addColumnWithId:(NSString *)identifier title:(NSString *)title width:(CGFloat)width {
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:identifier];
    column.title = title;
    column.width = width;
    [self.tableView addTableColumn:column];
}

- (void)reloadData {
    self.items = [self.dbHelper readAllData];
    [self.tableView reloadData];
}

#pragma mark - NSTableViewDataSource

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView {
    return self.items.count;
}

#pragma mark - NSTableViewDelegate

- (NSView *)tableView:(NSTableView *)tableView viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    NSString *identifier = tableColumn.identifier;
    NSTextField *cell = [tableView makeViewWithIdentifier:identifier owner:self];
    if (!cell) {
        cell = [[NSTextField alloc] initWithFrame:NSZeroRect];
        cell.identifier = identifier;
        cell.bezeled = NO;
        cell.drawsBackground = NO;
        cell.editable = NO;
        cell.selectable = NO;
    }

    NSDictionary *item = self.items[row];
    cell.stringValue = item[identifier] ?: @"";
    return cell;
}

#pragma mark - Actions

- (void)addClicked:(id)sender {
    [self showFormDialogWithItem:nil];
}

- (void)editSelectedRow:(id)sender {
    NSInteger row = self.tableView.selectedRow;
    if (row < 0 || row >= self.items.count) {
        [self showInfoAlert:@"Виберіть рядок для редагування"];
        return;
    }
    [self showFormDialogWithItem:self.items[row]];
}

- (void)showFormDialogWithItem:(NSDictionary *)item {
    BOOL isEdit = (item != nil);

    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = isEdit ? @"Редагувати запис" : @"Новий фільм / серіал";
    [alert addButtonWithTitle:isEdit ? @"Оновити" : @"Додати"];
    [alert addButtonWithTitle:@"Скасувати"];

    NSView *container = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 280, 96)];

    NSTextField *titleField = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 68, 280, 24)];
    titleField.placeholderString = @"Назва фільму або серіалу";
    if (isEdit) titleField.stringValue = item[@"title"];
    [container addSubview:titleField];

    NSTextField *authorField = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 36, 280, 24)];
    authorField.placeholderString = @"Студія / Автор";
    if (isEdit) authorField.stringValue = item[@"author"];
    [container addSubview:authorField];

    NSTextField *episodesField = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 4, 280, 24)];
    episodesField.placeholderString = @"Кількість переглянутих епізодів";
    if (isEdit) episodesField.stringValue = item[@"episodes"];
    [container addSubview:episodesField];

    alert.accessoryView = container;

    if ([alert runModal] == NSAlertFirstButtonReturn) {
        NSString *title = [titleField.stringValue stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        NSString *author = [authorField.stringValue stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        NSString *episodesStr = [episodesField.stringValue stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];

        if (title.length == 0 || author.length == 0 || episodesStr.length == 0) {
            [self showInfoAlert:@"Заповніть усі поля!"];
            return;
        }

        // Перевірка, що введено саме ціле число (аналог try-catch в Java)
        NSScanner *scanner = [NSScanner scannerWithString:episodesStr];
        NSInteger episodes = 0;
        if (![scanner scanInteger:&episodes] || !scanner.isAtEnd || episodes < 0) {
            [self showInfoAlert:@"У поле епізодів можна вводити лише невід'ємні цілі числа!"];
            return;
        }

        if (isEdit) {
            [self.dbHelper updateDataWithId:item[@"id"] title:title author:author episodes:episodes];
        } else {
            [self.dbHelper addCinemaWithTitle:title author:author episodes:episodes];
        }
        [self reloadData];
    }
}

- (void)deleteClicked:(id)sender {
    NSInteger row = self.tableView.selectedRow;
    if (row < 0 || row >= self.items.count) {
        [self showInfoAlert:@"Виберіть рядок для видалення"];
        return;
    }

    NSDictionary *item = self.items[row];
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = [NSString stringWithFormat:@"Видалити \"%@\"?", item[@"title"]];
    alert.informativeText = @"Ви впевнені, що хочете видалити цей запис?";
    [alert addButtonWithTitle:@"Так"];
    [alert addButtonWithTitle:@"Ні"];

    if ([alert runModal] == NSAlertFirstButtonReturn) {
        [self.dbHelper deleteOneRowWithId:item[@"id"]];
        [self reloadData];
    }
}

- (void)deleteAllClicked:(id)sender {
    if (self.items.count == 0) return;

    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"Видалити все?";
    alert.informativeText = @"Усі записи з бази даних буде видалено.";
    [alert addButtonWithTitle:@"Так"];
    [alert addButtonWithTitle:@"Ні"];

    if ([alert runModal] == NSAlertFirstButtonReturn) {
        [self.dbHelper deleteAllData];
        [self reloadData];
    }
}

- (void)showInfoAlert:(NSString *)message {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = message;
    [alert runModal];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    return YES;
}

@end
