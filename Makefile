TARGET := iphone:clang:latest:15.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = TikTokCustomColors
TikTokCustomColors_FILES = Tweak.xm
TikTokCustomColors_CFLAGS = -fobjc-arc
TikTokCustomColors_FRAMEWORKS = UIKit

include $(THEOS_MAKE_PATH)/tweak.mk
