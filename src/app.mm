#import <Cocoa/Cocoa.h>

#include "babypad.hpp"
#include "demo.hpp"
#include "input.hpp"
#include "sinco.hpp"

#include <cstdio>
#include <cstring>

static babypad::Device *gDevice = nullptr;

@interface StatusView : NSView
@end

@implementation StatusView
- (void)drawRect:(NSRect)dirty {
    (void)dirty;
    [[NSColor colorWithCalibratedRed:0.07 green:0.08 blue:0.10 alpha:1] setFill];
    NSRectFill(self.bounds);
    NSDictionary *title = @{
        NSForegroundColorAttributeName: [NSColor whiteColor],
        NSFontAttributeName: [NSFont systemFontOfSize:18 weight:NSFontWeightSemibold]
    };
    NSDictionary *body = @{
        NSForegroundColorAttributeName: [NSColor colorWithCalibratedWhite:0.82 alpha:1],
        NSFontAttributeName: [NSFont monospacedSystemFontOfSize:12 weight:NSFontWeightRegular]
    };
    [@"BabyPad" drawAtPoint:NSMakePoint(18, 86) withAttributes:title];
    const babypad::Pad &pad = gDevice ? gDevice->pad(0) : babypad::Pad{};
    (void)pad;
    int down = 0;
    int maxPressure = gDevice ? gDevice->channelPressure() : 0;
    if (gDevice) {
        for (int i = 0; i < babypad::kPadCount; ++i) {
            if (gDevice->pad(i).down) down += 1;
            if (gDevice->pad(i).pressure > maxPressure) maxPressure = gDevice->pad(i).pressure;
        }
    }
    NSString *line = [NSString stringWithFormat:@"%s\n%s\ndown %d   pressure %d\nClose to restore pad colors. Ableton still gets Master.",
                      gDevice ? gDevice->status() : "No device",
                      gDevice ? gDevice->firmware() : "",
                      down, maxPressure];
    [line drawInRect:NSMakeRect(18, 16, self.bounds.size.width - 36, 64) withAttributes:body];
}
@end

@interface AppDelegate : NSObject <NSApplicationDelegate>
@property(strong) NSWindow *window;
@property(strong) NSTimer *timer;
@end

@implementation AppDelegate
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    (void)note;
    gDevice = new babypad::Device();
    babypad::demoReset();
    if (!gDevice->open() || !gDevice->unlock()) {
        std::fprintf(stderr, "%s\n", gDevice->status());
    }

    NSRect frame = NSMakeRect(0, 0, 480, 140);
    self.window = [[NSWindow alloc] initWithContentRect:frame
                                              styleMask:(NSWindowStyleMaskTitled | NSWindowStyleMaskClosable)
                                                backing:NSBackingStoreBuffered
                                                  defer:NO];
    self.window.title = @"BabyPad";
    StatusView *view = [[StatusView alloc] initWithFrame:frame];
    self.window.contentView = view;
    [self.window center];
    [self.window makeKeyAndOrderFront:nil];

    self.timer = [NSTimer scheduledTimerWithTimeInterval:1.0 / 30.0
                                                 repeats:YES
                                                   block:^(NSTimer *timer) {
        (void)timer;
        babypad::Event event;
        while (gDevice->poll(event)) babypad::demoEvent(*gDevice, event);
        babypad::demoTick(*gDevice, 1.0f / 30.0f);
        gDevice->tick();
        [view setNeedsDisplay:YES];
    }];
}

- (void)applicationWillTerminate:(NSNotification *)note {
    (void)note;
    delete gDevice;
    gDevice = nullptr;
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    (void)sender;
    return YES;
}
@end

static int runSelfTest() {
    if (!sincoSelfTest() || !babypad::inputSelfTest() || !babypad::demoSelfTest()) {
        std::fprintf(stderr, "self-test failed\n");
        return 1;
    }
    std::printf("self-test ok\n");
    return 0;
}

static int runDump() {
    babypad::Device device;
    if (!device.open()) {
        std::fprintf(stderr, "%s\n", device.status());
        return 1;
    }
    std::printf("Listening for pad events. Ctrl-C to stop.\n");
    while (true) {
        babypad::Event event;
        while (device.poll(event)) {
            std::printf("type=%d pad=%d ch=%d note=%d vel=%d pressure=%d cc=%d value=%d\n",
                        int(event.type), event.pad, event.channel, event.note,
                        event.velocity, event.pressure, event.control, event.value);
        }
        [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
    }
}

int main(int argc, const char *argv[]) {
    if (argc > 1 && std::strcmp(argv[1], "--self-test") == 0) return runSelfTest();
    if (argc > 1 && std::strcmp(argv[1], "--dump") == 0) return runDump();

    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        AppDelegate *delegate = [AppDelegate new];
        app.delegate = delegate;
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        [app activateIgnoringOtherApps:YES];
        [app run];
    }
    return 0;
}
