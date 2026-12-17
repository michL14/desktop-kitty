.PHONY: build run test clean

build:
	swift build
	rm -rf "build/Petit Chat.app"
	mkdir -p "build/Petit Chat.app/Contents/MacOS" "build/Petit Chat.app/Contents/Resources/PetitChat_PetitChat.bundle"
	cp Info.plist "build/Petit Chat.app/Contents/Info.plist"
	cp "$$(swift build --show-bin-path)/PetitChat" "build/Petit Chat.app/Contents/MacOS/PetitChat"
	cp -R "$$(swift build --show-bin-path)/PetitChat_PetitChat.bundle/." "build/Petit Chat.app/Contents/Resources/PetitChat_PetitChat.bundle/"
	codesign --force --sign - "build/Petit Chat.app"
	codesign --verify --strict "build/Petit Chat.app"

run: build
	open "build/Petit Chat.app"

test:
	swift test

clean:
	swift package clean
	rm -rf "build/Petit Chat.app"
