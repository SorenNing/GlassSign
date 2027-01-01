#import "GSGlass.h"
#import <objc/message.h>

@implementation GSGlass
+ (void)applyBackgroundToView:(UIView *)view {
    CAGradientLayer *g = [CAGradientLayer layer];
    g.colors = @[(id)[UIColor colorWithRed:0.10 green:0.14 blue:0.38 alpha:1].CGColor,
                 (id)[UIColor colorWithRed:0.35 green:0.20 blue:0.55 alpha:1].CGColor,
                 (id)[UIColor colorWithRed:0.08 green:0.35 blue:0.45 alpha:1].CGColor];
    g.startPoint = CGPointMake(0, 0); g.endPoint = CGPointMake(1, 1);
    g.frame = view.bounds;
    // CALayer 没有 UIView 那套 autoresizingMask 属性（第 10 轮编译报错），
    // 尺寸变化靠各页 viewDidLayoutSubviews 调 updateBackgroundInView: 跟上。
    g.name = @"GSGradient";
    [view.layer insertSublayer:g atIndex:0];
}
+ (void)updateBackgroundInView:(UIView *)view {
    for (CALayer *l in view.layer.sublayers)
        if ([l.name isEqual:@"GSGradient"]) l.frame = view.bounds;
}
+ (UIVisualEffect *)glassEffect {
    Class cls = NSClassFromString(@"UIGlassEffect");   // iOS 26 液态玻璃
    // UIGlassEffect 只有类工厂 +effectWithStyle:（UIGlassEffectStyleRegular = 0），
    // 没有 -initWithStyle:；之前那样调在 iOS 26/27 启动第一张玻璃卡就
    // unrecognized selector 闪退。先查 selector 再调，失败退回毛玻璃，绝不崩。
    if (cls && [cls respondsToSelector:@selector(effectWithStyle:)]) {
        @try {
            id effect = ((id (*)(id, SEL, NSInteger))objc_msgSend)(cls, @selector(effectWithStyle:), 0);
            if (effect) return effect;
        } @catch (__unused NSException *e) {}
    }
    return [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
}
+ (UIView *)glassCard {
    UIVisualEffectView *v = [[UIVisualEffectView alloc] initWithEffect:[self glassEffect]];
    v.layer.cornerRadius = 22;
    v.layer.cornerCurve = kCACornerCurveContinuous;
    v.clipsToBounds = YES;
    v.layer.borderWidth = 0.5;
    v.layer.borderColor = [UIColor.whiteColor colorWithAlphaComponent:0.35].CGColor;
    return v;
}
+ (UIView *)contentViewOfCard:(UIView *)card {
    return [(UIVisualEffectView *)card contentView];
}
+ (UIButton *)glassButton:(NSString *)title target:(id)target action:(SEL)action {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    b.backgroundColor = [UIColor.whiteColor colorWithAlphaComponent:0.18];
    b.layer.cornerRadius = 16;
    b.layer.cornerCurve = kCACornerCurveContinuous;
    b.layer.borderWidth = 0.5;
    b.layer.borderColor = [UIColor.whiteColor colorWithAlphaComponent:0.4].CGColor;
    [b.heightAnchor constraintEqualToConstant:50].active = YES;
    [b addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    return b;
}
+ (UILabel *)label:(NSString *)text size:(CGFloat)size weight:(UIFontWeight)weight {
    UILabel *l = [UILabel new];
    l.text = text; l.numberOfLines = 0;
    l.font = [UIFont systemFontOfSize:size weight:weight];
    l.textColor = UIColor.whiteColor;
    return l;
}
+ (UITextField *)field:(NSString *)placeholder secure:(BOOL)secure {
    UITextField *f = [UITextField new];
    f.placeholder = placeholder;
    f.secureTextEntry = secure;
    f.textColor = UIColor.whiteColor;
    f.tintColor = UIColor.whiteColor;
    f.autocapitalizationType = UITextAutocapitalizationTypeNone;
    f.autocorrectionType = UITextAutocorrectionTypeNo;
    f.backgroundColor = [UIColor.whiteColor colorWithAlphaComponent:0.14];
    f.layer.cornerRadius = 12;
    f.layer.cornerCurve = kCACornerCurveContinuous;
    f.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 1)];
    f.leftViewMode = UITextFieldViewModeAlways;
    [f.heightAnchor constraintEqualToConstant:46].active = YES;
    return f;
}
@end
