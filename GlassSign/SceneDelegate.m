#import "SceneDelegate.h"
#import "GSViewControllers.h"

static UINavigationController *gsNav(UIViewController *vc, NSString *title, NSString *symbol) {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.tabBarItem = [[UITabBarItem alloc] initWithTitle:title
        image:[UIImage systemImageNamed:symbol] tag:0];
    nav.navigationBar.prefersLargeTitles = NO;
    return nav;
}
@implementation SceneDelegate
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session
    options:(UISceneConnectionOptions *)connectionOptions {
    UIWindowScene *ws = (UIWindowScene *)scene;
    self.window = [[UIWindow alloc] initWithWindowScene:ws];
    GSSignViewController *sign = [GSSignViewController new];
    GSLibraryViewController *library = [GSLibraryViewController new];
    library.signVC = sign;
    UITabBarController *tabs = [UITabBarController new];
    tabs.viewControllers = @[
        gsNav(sign, @"签名", @"signature"),
        gsNav(library, @"IPA 库", @"archivebox"),
        gsNav([GSCertsViewController new], @"证书", @"person.badge.key"),
        gsNav([GSRecordsViewController new], @"记录", @"clock.arrow.circlepath"),
    ];
    self.window.rootViewController = tabs;
    [self.window makeKeyAndVisible];
}
@end
