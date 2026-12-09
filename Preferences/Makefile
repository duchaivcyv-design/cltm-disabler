BUNDLE_NAME = CLTMDisablerPrefs
CLTMDisablerPrefs_BUNDLE_EXTENSION = bundle
CLTMDisablerPrefs_INSTALL_PATH = /Library/PreferenceBundles
CLTMDisablerPrefs_CLASS_FILES_DIR = .
CLTMDisablerPrefs_CLASS_FILES = PLRootListController.m

# Framework cho PLRootListController.m (UIAlertController, IORegistry đọc DVFS)
CLTMDisablerPrefs_FRAMEWORKS = Foundation UIKit IOKit

# Entitlements (file nằm cùng cấp Makefile này → path tương đối đúng)
CLTMDisablerPrefs_CODESIGN_FLAGS = -Sentitlements.plist

CLTMDisablerPrefs_RESOURCE_FOLDERS = Resources
CLTMDisablerPrefs_RESOURCES = \
	Resources/Root.plist \
	Resources/Normal.plist \
	Resources/Warning.plist \
	Resources/Danger.plist \
	Resources/vi.lproj \
	Resources/en_SG.lproj \
	Resources/zh-Hans.lproj \
	Resources/zh-Hant.lproj \
	Resources/ms.lproj

include $(THEOS)/makefiles/bundle.mk

CLTMDisablerPrefs_RESOURCE_FILES += Resources/CLTMBanner.png
