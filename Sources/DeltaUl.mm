#import "DeltaUI.h"
#include "LuaEngine.h"
#include "DeltaCrashGuard.h"

static UIWindow* g_overlayWindow = nil;
static UIButton* g_fab = nil;
static NSArray<NSDictionary*>* g_hubs = nil;

// Category so buttonTap can find its view controller
@interface UIResponder (DeltaVC)
- (UIViewController*)deltaVC;
@end

@implementation UIResponder (DeltaVC)
- (UIViewController*)deltaVC {
    UIResponder* r = self;
    while (r) {
        if ([r isKindOfClass:[UIViewController class]]) return (UIViewController*)r;
        r = r.nextResponder;
    }
    return nil;
}
@end

@implementation DeltaUI

+ (void)loadHubs {
    g_hubs = @[
        @{ @"name": @"Infinite Yield", @"url": @"https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source" },
        @{ @"name": @"Dex Explorer",   @"url": @"https://raw.githubusercontent.com/peyton2465/Dex/master/out.lua" },
        @{ @"name": @"SimpleSpy",      @"url": @"https://raw.githubusercontent.com/78n/SimpleSpy/master/SimpleSpy.lua" },
        // Thêm link menu của anh vào đây:
        // @{ @"name": @"My Menu", @"url": @"https://raw.githubusercontent.com/..." },
    ];
}

+ (void)showFloatingButton {
    [self loadHubs];

    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindowScene* scene = nil;
        for (UIScene* s in UIApplication.sharedApplication.connectedScenes) {
            if ([s isKindOfClass:[UIWindowScene class]]) {
                scene = (UIWindowScene*)s;
                break;
            }
        }
        if (!scene) {
            NSLog(@"[delta] no UIWindowScene available");
            return;
        }

        g_overlayWindow = [[UIWindow alloc] initWithWindowScene:scene];
        g_overlayWindow.windowLevel = UIWindowLevelAlert + 100;
        g_overlayWindow.backgroundColor = [UIColor clearColor];
        g_overlayWindow.rootViewController = [UIViewController new];
        g_overlayWindow.hidden = NO;

        CGFloat size = 56.0;
        g_fab = [UIButton buttonWithType:UIButtonTypeCustom];
        g_fab.frame = CGRectMake(20, 200, size, size);
        g_fab.backgroundColor = [UIColor colorWithRed:0.0 green:0.78 blue:0.33 alpha:0.92];
        g_fab.layer.cornerRadius = size / 2;
        g_fab.layer.shadowColor = UIColor.blackColor.CGColor;
        g_fab.layer.shadowOpacity = 0.4;
        g_fab.layer.shadowOffset = CGSizeMake(0, 2);
        g_fab.layer.shadowRadius = 4;
        [g_fab setTitle:@"Δ" forState:UIControlStateNormal];
        g_fab.titleLabel.font = [UIFont boldSystemFontOfSize:26];
        [g_fab setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];

        UIPanGestureRecognizer* pan = [[UIPanGestureRecognizer alloc]
            initWithTarget:self action:@selector(handlePan:)];
        [g_fab addGestureRecognizer:pan];

        [g_fab addTarget:self action:@selector(openPanel)
                forControlEvents:UIControlEventTouchUpInside];

        [g_overlayWindow.rootViewController.view addSubview:g_fab];

        NSLog(@"[delta] floating button shown");
    });
}

+ (void)handlePan:(UIPanGestureRecognizer*)pan {
    UIView* v = pan.view;
    if (!v || !v.superview) return;
    CGPoint t = [pan translationInView:v.superview];
    v.center = CGPointMake(v.center.x + t.x, v.center.y + t.y);
    [pan setTranslation:CGPointZero inView:v.superview];

    if (pan.state == UIGestureRecognizerStateEnded) {
        CGFloat halfW = v.bounds.size.width / 2;
        CGFloat screenW = v.superview.bounds.size.width;
        CGFloat targetX = (v.center.x < screenW / 2) ? halfW + 8 : screenW - halfW - 8;
        [UIView animateWithDuration:0.2 animations:^{
            v.center = CGPointMake(targetX, v.center.y);
        }];
    }
}

+ (void)openPanel {
    UIViewController* vc = [UIViewController new];
    vc.view.backgroundColor = [UIColor colorWithRed:0.08 green:0.08 blue:0.1 alpha:0.96];
    vc.modalPresentationStyle = UIModalPresentationFormSheet;

    CGFloat w = 340, h = 420;
    UIView* root = vc.view;
    root.frame = CGRectMake(0, 0, w, h);

    UILabel* title = [[UILabel alloc] initWithFrame:CGRectMake(16, 12, w-32, 28)];
    title.text = @"Delta Executor";
    title.textColor = UIColor.whiteColor;
    title.font = [UIFont boldSystemFontOfSize:18];
    [root addSubview:title];

    UILabel* status = [[UILabel alloc] initWithFrame:CGRectMake(16, 42, w-32, 20)];
    status.textColor = [UIColor colorWithRed:1 green:0.6 blue:0.2 alpha:1];
    status.font = [UIFont systemFontOfSize:12];
    status.userInteractionEnabled = YES;
    status.tag = 102;
    if (CrashGuard::IsSafeMode()) {
        status.text = @"SAFE MODE — scripts blocked. Tap to disable.";
    } else {
        NSString* msg = Luau::g_ready && Luau::GetMainState()
            ? @"Ready"
            : @"Luau not ready — check log";
        status.text = msg;
        status.textColor = Luau::g_ready ? [UIColor greenColor] : [UIColor orangeColor];
    }
    [status addGestureRecognizer:[[UITapGestureRecognizer alloc]
        initWithTarget:self action:@selector(toggleSafeMode:)]];
    [root addSubview:status];

    UITextView* tv = [[UITextView alloc] initWithFrame:CGRectMake(12, 70, w-24, 180)];
    tv.backgroundColor = [UIColor colorWithWhite:0.12 alpha:1];
    tv.textColor = UIColor.whiteColor;
    tv.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightRegular];
    tv.autocorrectionType = UITextAutocorrectionTypeNo;
    tv.autocapitalizationType = UITextAutocapitalizationTypeNone;
    tv.layer.cornerRadius = 6;
    tv.tag = 100;
    [root addSubview:tv];

    NSArray* titles = @[@"Execute", @"Clear", @"Paste", @"Hubs"];
    for (int i = 0; i < (int)titles.count; i++) {
        UIButton* b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(12 + i * 80, 258, 74, 36);
        [b setTitle:titles[i] forState:UIControlStateNormal];
        b.backgroundColor = (i == 0)
            ? [UIColor colorWithRed:0 green:0.78 blue:0.33 alpha:1]
            : [UIColor colorWithWhite:0.2 alpha:1];
        [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        b.layer.cornerRadius = 6;
        b.tag = 200 + i;
        [b addTarget:self action:@selector(buttonTap:)
            forControlEvents:UIControlEventTouchUpInside];
        [root addSubview:b];
    }

    UILabel* out = [[UILabel alloc] initWithFrame:CGRectMake(12, 304, w-24, 100)];
    out.numberOfLines = 0;
    out.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
    out.textColor = [UIColor colorWithRed:0.4 green:1 blue:0.4 alpha:1];
    out.tag = 101;
    out.text = @"Output will appear here.";
    [root addSubview:out];

    UIViewController* presenter = g_overlayWindow.rootViewController;
    [presenter presentViewController:vc animated:YES completion:nil];
}

+ (void)toggleSafeMode:(UITapGestureRecognizer*)g {
    CrashGuard::SetSafeMode(!CrashGuard::IsSafeMode());
    UILabel* l = (UILabel*)g.view;
    if (CrashGuard::IsSafeMode()) {
        l.text = @"SAFE MODE — scripts blocked. Tap to disable.";
        l.textColor = [UIColor colorWithRed:1 green:0.6 blue:0.2 alpha:1];
    } else {
        l.text = @"Ready";
        l.textColor = [UIColor greenColor];
    }
}

+ (void)buttonTap:(UIButton*)sender {
    UIViewController* vc = sender.deltaVC;
    if (!vc) return;
    UITextView* tv = [vc.view viewWithTag:100];
    UILabel* out = [vc.view viewWithTag:101];

    switch (sender.tag - 200) {
        case 0: {
            if (CrashGuard::IsSafeMode()) {
                out.textColor = [UIColor orangeColor];
                out.text = @"Safe mode active. Tap status label to disable.";
                return;
            }
            std::string err;
            bool ok = Luau::Execute(std::string(tv.text.UTF8String), &err);
            out.textColor = ok
                ? [UIColor colorWithRed:0.4 green:1 blue:0.4 alpha:1]
                : [UIColor colorWithRed:1 green:0.4 blue:0.4 alpha:1];
            out.text = ok ? @"Executed OK." : [NSString stringWithFormat:@"Error: %s", err.c_str()];
            break;
        }
        case 1:
            tv.text = @"";
            out.text = @"";
            break;
        case 2:
            tv.text = UIPasteboard.generalPasteboard.string ?: @"";
            break;
        case 3: {
            UIAlertController* ac = [UIAlertController
                alertControllerWithTitle:@"Script Hubs"
                message:@"Tap to load into editor"
                preferredStyle:UIAlertControllerStyleActionSheet];
            for (NSDictionary* hub in g_hubs) {
                [ac addAction:[UIAlertAction actionWithTitle:hub[@"name"]
                    style:UIAlertActionStyleDefault handler:^(UIAlertAction* a) {
                    tv.text = [NSString stringWithFormat:
                        @"loadstring(game:HttpGet(\"%@\"))()", hub[@"url"]];
                }]];
            }
            [ac addAction:[UIAlertAction actionWithTitle:@"Cancel"
                style:UIAlertActionStyleCancel handler:nil]];
            [vc presentViewController:ac animated:YES completion:nil];
            break;
        }
    }
}

@end
