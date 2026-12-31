#import "DatabaseHelper.h"
#import <sqlite3.h>

@interface DatabaseHelper () {
    sqlite3 *_db;
}
@property (nonatomic, strong) NSString *dbPath;
@end

@implementation DatabaseHelper

- (instancetype)init {
    self = [super init];
    if (self) {
        // Зберігаємо файл БД у стандартній папці Application Support
        NSArray *paths = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES);
        NSString *appSupportDir = [paths.firstObject stringByAppendingPathComponent:@"zalikProjekt2.0"];
        [[NSFileManager defaultManager] createDirectoryAtPath:appSupportDir withIntermediateDirectories:YES attributes:nil error:nil];
        
        _dbPath = [appSupportDir stringByAppendingPathComponent:@"CinemaSerialy.db"];
        [self openDatabaseAndCreateTable];
    }
    return self;
}

- (void)openDatabaseAndCreateTable {
    if (sqlite3_open(_dbPath.UTF8String, &_db) == SQLITE_OK) {
        const char *createSQL =
            "CREATE TABLE IF NOT EXISTS my_catalogue ("
            "_id INTEGER PRIMARY KEY AUTOINCREMENT, "
            "movie_title TEXT, "
            "movie_author TEXT, "
            "episodes_watched INTEGER);";
        char *errMsg;
        if (sqlite3_exec(_db, createSQL, NULL, NULL, &errMsg) != SQLITE_OK) {
            NSLog(@"Помилка створення таблиці: %s", errMsg);
            sqlite3_free(errMsg);
        }
    } else {
        NSLog(@"Не вдалося відкрити базу даних");
    }
}

- (BOOL)addCinemaWithTitle:(NSString *)title author:(NSString *)author episodes:(NSInteger)episodes {
    const char *sql = "INSERT INTO my_catalogue (movie_title, movie_author, episodes_watched) VALUES (?, ?, ?);";
    sqlite3_stmt *stmt;
    if (sqlite3_prepare_v2(_db, sql, -1, &stmt, NULL) == SQLITE_OK) {
        sqlite3_bind_text(stmt, 1, title.UTF8String, -1, SQLITE_TRANSIENT);
        sqlite3_bind_text(stmt, 2, author.UTF8String, -1, SQLITE_TRANSIENT);
        sqlite3_bind_int(stmt, 3, (int)episodes);
        
        BOOL success = (sqlite3_step(stmt) == SQLITE_DONE);
        sqlite3_finalize(stmt);
        return success;
    }
    return NO;
}

- (NSArray<NSDictionary *> *)readAllData {
    NSMutableArray *result = [NSMutableArray array];
    const char *sql = "SELECT _id, movie_title, movie_author, episodes_watched FROM my_catalogue;";
    sqlite3_stmt *stmt;
    
    if (sqlite3_prepare_v2(_db, sql, -1, &stmt, NULL) == SQLITE_OK) {
        while (sqlite3_step(stmt) == SQLITE_ROW) {
            NSString *rowId = [NSString stringWithFormat:@"%d", sqlite3_column_int(stmt, 0)];
            const unsigned char *titleChars = sqlite3_column_text(stmt, 1);
            const unsigned char *authorChars = sqlite3_column_text(stmt, 2);
            NSString *episodes = [NSString stringWithFormat:@"%d", sqlite3_column_int(stmt, 3)];
            
            NSDictionary *row = @{
                @"id": rowId,
                @"title": titleChars ? [NSString stringWithUTF8String:(const char *)titleChars] : @"",
                @"author": authorChars ? [NSString stringWithUTF8String:(const char *)authorChars] : @"",
                @"episodes": episodes
            };
            [result addObject:row];
        }
        sqlite3_finalize(stmt);
    }
    return result;
}

- (BOOL)updateDataWithId:(NSString *)rowId title:(NSString *)title author:(NSString *)author episodes:(NSInteger)episodes {
    const char *sql = "UPDATE my_catalogue SET movie_title = ?, movie_author = ?, episodes_watched = ? WHERE _id = ?;";
    sqlite3_stmt *stmt;
    if (sqlite3_prepare_v2(_db, sql, -1, &stmt, NULL) == SQLITE_OK) {
        sqlite3_bind_text(stmt, 1, title.UTF8String, -1, SQLITE_TRANSIENT);
        sqlite3_bind_text(stmt, 2, author.UTF8String, -1, SQLITE_TRANSIENT);
        sqlite3_bind_int(stmt, 3, (int)episodes);
        sqlite3_bind_int(stmt, 4, rowId.intValue);
        
        BOOL success = (sqlite3_step(stmt) == SQLITE_DONE);
        sqlite3_finalize(stmt);
        return success;
    }
    return NO;
}

- (BOOL)deleteOneRowWithId:(NSString *)rowId {
    const char *sql = "DELETE FROM my_catalogue WHERE _id = ?;";
    sqlite3_stmt *stmt;
    if (sqlite3_prepare_v2(_db, sql, -1, &stmt, NULL) == SQLITE_OK) {
        sqlite3_bind_int(stmt, 1, rowId.intValue);
        BOOL success = (sqlite3_step(stmt) == SQLITE_DONE);
        sqlite3_finalize(stmt);
        return success;
    }
    return NO;
}

- (BOOL)deleteAllData {
    const char *sql = "DELETE FROM my_catalogue;";
    char *errMsg;
    return (sqlite3_exec(_db, sql, NULL, NULL, &errMsg) == SQLITE_OK);
}

- (void)dealloc {
    if (_db) {
        sqlite3_close(_db);
    }
}

@end
