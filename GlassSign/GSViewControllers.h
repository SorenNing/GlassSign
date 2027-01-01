#import <UIKit/UIKit.h>
NS_ASSUME_NONNULL_BEGIN
@interface GSSignViewController : UIViewController
- (void)useLibraryItem:(NSDictionary *)item;   // 从 IPA 库跳过来预选
@end
@interface GSLibraryViewController : UIViewController
@property (nonatomic, weak, nullable) GSSignViewController *signVC;
@end
@interface GSCertsViewController : UIViewController
@end
@interface GSRecordsViewController : UIViewController
@end
NS_ASSUME_NONNULL_END
