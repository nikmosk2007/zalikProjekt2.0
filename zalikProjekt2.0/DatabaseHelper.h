#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface DatabaseHelper : NSObject

- (instancetype)init;
- (BOOL)addCinemaWithTitle:(NSString *)title author:(NSString *)author episodes:(NSInteger)episodes;
- (NSArray<NSDictionary *> *)readAllData;
- (BOOL)updateDataWithId:(NSString *)rowId title:(NSString *)title author:(NSString *)author episodes:(NSInteger)episodes;
- (BOOL)deleteOneRowWithId:(NSString *)rowId;
- (BOOL)deleteAllData;

@end

NS_ASSUME_NONNULL_END
