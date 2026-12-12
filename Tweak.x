#import <UIKit/UIKit.h>

static UIView *blackOverlayView = nil;
static BOOL hasShownInitialCover = NO;

static void HideBlackOverlay(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (blackOverlayView) {
            [blackOverlayView removeFromSuperview];
            blackOverlayView = nil;
        }
    });
}

%ctor {
    // Wait until iOS finishes creating the main window before attaching the overlay
    [[NSNotificationCenter defaultCenter] addObserverForName:UIWindowDidBecomeVisibleNotification
                                                      object:nil
                                                       queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification *note) {
        UIWindow *window = note.object;
        if (![window isKindOfClass:[UIWindow class]]) return;

        // If CalLock opens its window, remove the black cover immediately
        NSString *cls = NSStringFromClass([window class]);
        if (window.windowLevel > UIWindowLevelNormal || [cls containsString:@"Cal"] || [cls containsString:@"Lock"]) {
            HideBlackOverlay();
            return;
        }

        if (hasShownInitialCover || window.windowLevel != UIWindowLevelNormal) return;
        hasShownInitialCover = YES;

        blackOverlayView = [[UIView alloc] initWithFrame:window.bounds];
        blackOverlayView.backgroundColor = [UIColor blackColor];
        blackOverlayView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        blackOverlayView.userInteractionEnabled = NO;
        [window addSubview:blackOverlayView];

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            HideBlackOverlay();
        });
    }];
}
