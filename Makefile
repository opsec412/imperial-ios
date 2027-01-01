TARGET := iphone:clang:latest:15.0
ARCHS = arm64
INSTALL_TARGET_PROCESSES = Standoff2

THEOS_DEVICE_IP = 127.0.0.1

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = Imperial

Imperial_FILES = Tweak.xm Il2CppResolver.mm AimCore.mm ESP.mm SkinChanger.mm Menu.mm Fishhook.c Hooks.mm Config.mm AntiDetect.mm
Imperial_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unused-variable -Wno-unused-function -Wno-nullability-completeness -I. -fno-modules -fno-cxx-modules -fno-implicit-module-maps
Imperial_FRAMEWORKS = UIKit Foundation QuartzCore CoreGraphics Metal MetalKit Security
Imperial_LDFLAGS = -Wl,-segalign,4000 -L. -ldobby

include $(THEOS_MAKE_PATH)/tweak.mk
