CXX = clang++
OUT = babypad
CXXFLAGS = -O2 -Wall -Wextra -std=c++17 -fobjc-arc -Isrc -Iinclude
FRAMEWORKS = -framework Cocoa -framework CoreMIDI -framework CoreFoundation -framework Foundation
SRC = src/app.mm src/device.mm src/sinco.cpp src/input.cpp src/demo.cpp

.PHONY: all run test dump clean

all: $(OUT)

$(OUT): $(SRC) include/babypad.hpp src/sinco.hpp src/input.hpp src/demo.hpp
	$(CXX) $(CXXFLAGS) $(FRAMEWORKS) $(SRC) -o $(OUT)
	codesign --force --sign - $(OUT)

run: $(OUT)
	./$(OUT)

test: $(OUT)
	./$(OUT) --self-test

dump: $(OUT)
	./$(OUT) --dump

clean:
	rm -f $(OUT)
