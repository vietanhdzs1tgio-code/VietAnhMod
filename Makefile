ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0
include $(THEOS)/makefiles/common.mk
LIBRARY_NAME = RobloxExec
RobloxExec_FILES = Tweak.mm
RobloxExec_FRAMEWORKS = UIKit Foundation
RobloxExec_LIBRARIES = substrate
RobloxExec_CFLAGS = -fobjc-arc -O2
RobloxExec_LDFLAGS = -Wl,-undefined,dynamic_lookup
include $(THEOS)/makefiles/library.mk
