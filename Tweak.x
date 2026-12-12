#import <UIKit/UIKit.h>

@interface BlackCoverManager : NSObject
+ (void)showBlackOverlay;
+ (void)hideBlackOverlay;
@end

static UIView *blackOverlayView = nil;

@implementation BlackCoverManager

+ (void)showBlackOverlay {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (blackOverlayView != nil) return;

        UIWindow *keyWindow = nil;
        for (UIWindowScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if (scene.activationState == UISceneActivationStateForegroundActive) {
                for (UIWindow *window in scene.windows) {
                    // Target only the standard main app window, ignore higher-level lock windows
                    if (window.isKeyWindow && window.windowLevel == UIWindowLevelNormal) {
                        keyWindow = window;
                        break;
                    }
                }
            }
        }

        if (!keyWindow) {
            for (UIWindow *window in [UIApplication sharedApplication].windows) {
                if (window.windowLevel == UIWindowLevelNormal) {
                    keyWindow = window;
                    break;
                }
            }
        }

        if (keyWindow) {
            blackOverlayView = [[UIView alloc] initWithFrame:keyWindow.bounds];
            blackOverlayView.backgroundColor = [UIColor blackColor];
            blackOverlayView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            blackOverlayView.userInteractionEnabled = NO; // Prevents blocking touches to CalLock

            // Insert above Instagram's launch view, or keep it below newly added overlay windows
            [keyWindow addSubview:blackOverlayView];
        }
    });
}

+ (void)hideBlackOverlay {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (blackOverlayView) {
            [blackOverlayView removeFromSuperview];
            blackOverlayView = nil;
        }
    });
}

@end

// 1. Show the black cover immediately at launch
%hook UIApplication

- (void)_run {
    dispatch_async(dispatch_get_main_queue(), ^{
        [BlackCoverManager showBlackOverlay];
    });
    %orig;
}

%end

// 2. If CalLock creates its own UIWindow, immediately drop the black cover
%hook UIWindow

- (void)makeKeyAndVisible {
    %orig;
    if (self.windowLevel > UIWindowLevelNormal || [NSStringFromClass([self class]) containsString:@"Cal"] || [NSStringFromClass([self class]) containsString:@"Lock"]) {
        [BlackCoverManager hideBlackOverlay];
    }
}

- (void)didAddSubview:(UIView *)subview {
    %orig;
    // Keep the black overlay underneath any new lock screen subview added after it
    if (blackOverlayView && subview != blackOverlayView && [subview isDescendantOfView:self]) {
        NSString *className = NSStringFromClass([subview class]);
        if ([className containsString:@"Cal"] || [className containsString:@"Lock"] || [className containsString:@"Passcode"]) {
            [BlackCoverManager hideBlackOverlay];
        }
    }
}

%end

// 3. Fallback timer: remove the black screen after 1.2 seconds so it never traps the screen
%hook UIViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [BlackCoverManager hideBlackOverlay];
    });
}

%end
