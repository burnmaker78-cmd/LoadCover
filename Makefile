TARGET := iphone:clang:latest:14.0
INSTALL_TARGET_PROCESSES = Instagram
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = BlackLaunchCover
BlackLaunchCover_FILES = Tweak.x
BlackLaunchCover_FRAMEWORKS = UIKit
BlackLaunchCover_CFLAGS = -fobjc-arc

include $(THEOS)/makefiles/tweak.mk
