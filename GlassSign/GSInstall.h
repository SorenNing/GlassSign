// GSInstall.h - semi-local 安装：本地 HTTP 放 IPA，manifest 经 api.palera.in/genPlist 中转。
#import <UIKit/UIKit.h>
NS_ASSUME_NONNULL_BEGIN
@interface GSInstall : NSObject
+ (void)installIPAAtPath:(NSString *)ipaPath
                    name:(NSString *)name
                bundleId:(NSString *)bundleId
                 version:(NSString *)version
            fromViewController:(UIViewController *)vc;
@end
NS_ASSUME_NONNULL_END
