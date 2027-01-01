// GSGlass.h - 液态玻璃 UI 小工具：iOS 26+ 用 UIGlassEffect，低版本毛玻璃兜底。
#import <UIKit/UIKit.h>
NS_ASSUME_NONNULL_BEGIN
@interface GSGlass : NSObject
+ (void)applyBackgroundToView:(UIView *)view;                 // 渐变底，玻璃才有得折射
+ (void)updateBackgroundInView:(UIView *)view;                // layout 时渐变跟上 view 尺寸
+ (UIView *)glassCard;                                        // 玻璃卡片容器，内容加到 contentView
+ (UIView *)contentViewOfCard:(UIView *)card;
+ (UIButton *)glassButton:(NSString *)title target:(id)target action:(SEL)action;
+ (UILabel *)label:(NSString *)text size:(CGFloat)size weight:(UIFontWeight)weight;
+ (UITextField *)field:(NSString *)placeholder secure:(BOOL)secure;
@end
NS_ASSUME_NONNULL_END
