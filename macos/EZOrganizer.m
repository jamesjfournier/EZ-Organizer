#import <AppKit/AppKit.h>
#import <util.h>
#include <stdlib.h>
#include <unistd.h>
#include <signal.h>
#include <sys/ioctl.h>

static NSColor *Palette(int index, BOOL bright) {
    static NSColor *normal[8];
    static NSColor *vivid[8];
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        normal[0] = [NSColor blackColor];
        normal[1] = [NSColor colorWithCalibratedRed:0.86 green:0.20 blue:0.18 alpha:1];
        normal[2] = [NSColor colorWithCalibratedRed:0.30 green:0.78 blue:0.28 alpha:1];
        normal[3] = [NSColor colorWithCalibratedRed:0.92 green:0.78 blue:0.16 alpha:1];
        normal[4] = [NSColor colorWithCalibratedRed:0.26 green:0.51 blue:0.96 alpha:1];
        normal[5] = [NSColor colorWithCalibratedRed:0.78 green:0.36 blue:0.82 alpha:1];
        normal[6] = [NSColor colorWithCalibratedRed:0.22 green:0.78 blue:0.82 alpha:1];
        normal[7] = [NSColor whiteColor];
        vivid[0] = [NSColor grayColor];
        vivid[1] = [NSColor colorWithCalibratedRed:1 green:0.35 blue:0.32 alpha:1];
        vivid[2] = [NSColor colorWithCalibratedRed:0.45 green:0.95 blue:0.42 alpha:1];
        vivid[3] = [NSColor colorWithCalibratedRed:1 green:0.92 blue:0.35 alpha:1];
        vivid[4] = [NSColor colorWithCalibratedRed:0.45 green:0.68 blue:1 alpha:1];
        vivid[5] = [NSColor colorWithCalibratedRed:0.95 green:0.55 blue:1 alpha:1];
        vivid[6] = [NSColor colorWithCalibratedRed:0.45 green:0.95 blue:1 alpha:1];
        vivid[7] = [NSColor whiteColor];
    });
    return (bright ? vivid : normal)[index & 7];
}

typedef struct {
    unichar ch;
    uint8_t fg;
    uint8_t bg;
    uint8_t dim;
} Cell;

@interface TerminalView : NSView
@property (nonatomic) CGFloat fontSize;
@property (nonatomic, copy) void (^onExit)(void);
@property (nonatomic, copy) void (^onTitle)(NSString *);
@property (nonatomic, copy) void (^onZoom)(CGFloat);
- (void)startScript:(NSString *)script;
- (void)stop;
- (void)fit;
@end

@implementation TerminalView {
    Cell *_cells;
    int _cols, _rows, _cursorCol, _cursorRow;
    BOOL _cursorOn, _dim;
    uint8_t _fg, _bg;
    int _master;
    pid_t _child;
    dispatch_source_t _reader;
    uint8_t _utf[8];
    int _utfLen, _utfNeed;
    int _mode;
    NSMutableString *_seq;
}

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _fontSize = 16;
        _cursorOn = YES;
        _fg = 7;
        _bg = 0;
        _master = -1;
        _child = -1;
        _seq = [NSMutableString string];
        [self rebuildGridKeepingText:NO];
    }
    return self;
}

- (void)dealloc {
    [self stop];
    free(_cells);
}

- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstResponder { return YES; }

- (NSFont *)font {
    return [NSFont fontWithName:@"Menlo" size:_fontSize] ?: [NSFont monospacedSystemFontOfSize:_fontSize weight:NSFontWeightRegular];
}

- (NSSize)cellSize {
    NSFont *font = [self font];
    CGFloat width = ceil([@"M" sizeWithAttributes:@{NSFontAttributeName: font}].width);
    CGFloat height = ceil(font.ascender - font.descender + font.leading);
    return NSMakeSize(MAX(1, width), MAX(1, height));
}

- (void)rebuildGridKeepingText:(BOOL)keep {
    NSSize cell = [self cellSize];
    int cols = MAX(20, (int)(self.bounds.size.width / cell.width));
    int rows = MAX(8, (int)(self.bounds.size.height / cell.height));
    if (keep && cols == _cols && rows == _rows) return;
    Cell *next = calloc((size_t)cols * (size_t)rows, sizeof(Cell));
    for (int i = 0; i < cols * rows; i++) {
        next[i].ch = ' ';
        next[i].fg = 7;
    }
    if (keep && _cells) {
        int copyRows = MIN(rows, _rows);
        int copyCols = MIN(cols, _cols);
        for (int r = 0; r < copyRows; r++) {
            memcpy(&next[r * cols], &_cells[r * _cols], (size_t)copyCols * sizeof(Cell));
        }
    }
    free(_cells);
    _cells = next;
    _cols = cols;
    _rows = rows;
    if (_cursorCol >= _cols) _cursorCol = _cols - 1;
    if (_cursorRow >= _rows) _cursorRow = _rows - 1;
}

- (Cell *)cellAtRow:(int)row col:(int)col {
    return &_cells[row * _cols + col];
}

- (void)fit {
    int oldCols = _cols, oldRows = _rows;
    [self rebuildGridKeepingText:YES];
    if (_master < 0 || (_cols == oldCols && _rows == oldRows)) {
        [self setNeedsDisplay:YES];
        return;
    }
    struct winsize size = {0};
    size.ws_row = (unsigned short)_rows;
    size.ws_col = (unsigned short)_cols;
    ioctl(_master, TIOCSWINSZ, &size);
    if (_child > 0) kill(_child, SIGWINCH);
    [self setNeedsDisplay:YES];
}

- (void)setFrameSize:(NSSize)newSize {
    [super setFrameSize:newSize];
    [self fit];
}

- (void)clearAll {
    for (int i = 0; i < _cols * _rows; i++) {
        _cells[i].ch = ' ';
        _cells[i].fg = 7;
        _cells[i].bg = 0;
        _cells[i].dim = 0;
    }
    _cursorCol = 0;
    _cursorRow = 0;
}

- (void)lineFeed {
    _cursorRow++;
    if (_cursorRow >= _rows) {
        memmove(_cells, _cells + _cols, (size_t)(_rows - 1) * (size_t)_cols * sizeof(Cell));
        Cell *last = _cells + (_rows - 1) * _cols;
        for (int c = 0; c < _cols; c++) {
            last[c].ch = ' ';
            last[c].fg = 7;
            last[c].bg = 0;
            last[c].dim = 0;
        }
        _cursorRow = _rows - 1;
    }
}

- (void)putChar:(unichar)ch {
    if (_cursorCol >= _cols) {
        _cursorCol = 0;
        [self lineFeed];
    }
    Cell *cell = [self cellAtRow:_cursorRow col:_cursorCol];
    cell->ch = ch;
    cell->fg = _fg;
    cell->bg = _bg;
    cell->dim = _dim;
    _cursorCol++;
}

- (void)applySGR:(NSArray<NSString *> *)codes {
    if (codes.count == 0) codes = @[@"0"];
    for (NSString *item in codes) {
        int code = item.intValue;
        if (code == 0) { _fg = 7; _bg = 0; _dim = NO; }
        else if (code == 1 || code == 22) { _dim = NO; }
        else if (code == 2) { _dim = YES; }
        else if (code >= 30 && code <= 37) { _fg = (uint8_t)(code - 30); }
        else if (code == 39) { _fg = 7; }
        else if (code >= 40 && code <= 47) { _bg = (uint8_t)(code - 40); }
        else if (code == 49) { _bg = 0; }
        else if (code >= 90 && code <= 97) { _fg = (uint8_t)(8 + code - 90); }
        else if (code >= 100 && code <= 107) { _bg = (uint8_t)(8 + code - 100); }
    }
}

- (NSColor *)colorForIndex:(uint8_t)index {
    if (index >= 8) return Palette(index - 8, YES);
    return Palette(index, NO);
}

- (void)finishCSI:(NSString *)body command:(unichar)command {
    BOOL priv = [body hasPrefix:@"?"];
    NSString *nums = priv ? [body substringFromIndex:1] : body;
    NSArray *parts = [nums componentsSeparatedByString:@";"];
    if ([parts isEqualToArray:@[@""]]) parts = @[];
    if (command == 'H' || command == 'f') {
        int row = parts.count > 0 ? MAX(1, [parts[0] intValue]) : 1;
        int col = parts.count > 1 ? MAX(1, [parts[1] intValue]) : 1;
        _cursorRow = MIN(_rows - 1, row - 1);
        _cursorCol = MIN(_cols - 1, col - 1);
    } else if (command == 'J') {
        int mode = parts.count > 0 ? [parts[0] intValue] : 0;
        if (mode == 2) [self clearAll];
    } else if (command == 'm') {
        [self applySGR:parts];
    } else if (priv && (command == 'h' || command == 'l')) {
        for (NSString *part in parts) {
            int code = part.intValue;
            if (code == 25) _cursorOn = command == 'h';
            if (code == 1049 && command == 'h') [self clearAll];
        }
    }
}

- (void)finishOSC:(NSString *)body {
    if ([body hasPrefix:@"0;"] || [body hasPrefix:@"2;"]) {
        if (self.onTitle) self.onTitle([body substringFromIndex:2]);
    }
}

- (void)feedBytes:(const uint8_t *)bytes length:(NSUInteger)length {
    for (NSUInteger i = 0; i < length; i++) {
        uint8_t byte = bytes[i];
        if (_mode == 1) {
            _mode = 0;
            if (byte == '[') { _mode = 2; [_seq setString:@""]; continue; }
            if (byte == ']') { _mode = 3; [_seq setString:@""]; continue; }
            continue;
        }
        if (_mode == 2) {
            if (byte >= 0x40 && byte <= 0x7E) {
                [self finishCSI:_seq command:byte];
                _mode = 0;
            } else {
                [_seq appendFormat:@"%c", byte];
            }
            continue;
        }
        if (_mode == 3) {
            if (byte == 0x07) {
                [self finishOSC:_seq];
                _mode = 0;
            } else {
                [_seq appendFormat:@"%c", byte];
            }
            continue;
        }
        if (byte == 0x1b) { _mode = 1; _utfLen = 0; continue; }
        if (byte == '\n') { _cursorCol = 0; [self lineFeed]; continue; }
        if (byte == '\r') { _cursorCol = 0; continue; }
        if (byte == 0x08) { if (_cursorCol > 0) _cursorCol--; continue; }
        if (byte < 0x20) continue;
        if (_utfLen == 0) {
            if (byte < 0x80) { [self putChar:byte]; continue; }
            _utf[0] = byte;
            _utfLen = 1;
            if ((byte & 0xE0) == 0xC0) _utfNeed = 2;
            else if ((byte & 0xF0) == 0xE0) _utfNeed = 3;
            else if ((byte & 0xF8) == 0xF0) _utfNeed = 4;
            else _utfLen = 0;
            continue;
        }
        _utf[_utfLen++] = byte;
        if (_utfLen >= _utfNeed) {
            NSString *text = [[NSString alloc] initWithBytes:_utf length:_utfLen encoding:NSUTF8StringEncoding];
            [self putChar:text.length ? [text characterAtIndex:0] : '?'];
            _utfLen = 0;
        }
    }
    [self setNeedsDisplay:YES];
}

- (void)startScript:(NSString *)script {
    [self rebuildGridKeepingText:NO];
    char **argv = calloc(3, sizeof(char *));
    argv[0] = strdup("/usr/bin/ruby");
    argv[1] = strdup(script.UTF8String);
    NSMutableDictionary *env = [[[NSProcessInfo processInfo] environment] mutableCopy];
    env[@"TERM"] = @"xterm-256color";
    env[@"TERM_PROGRAM"] = @"EZOrganizer";
    if (!env[@"LANG"]) env[@"LANG"] = @"en_US.UTF-8";
    NSArray *keys = [[env allKeys] sortedArrayUsingSelector:@selector(compare:)];
    char **envp = calloc(keys.count + 1, sizeof(char *));
    for (NSUInteger i = 0; i < keys.count; i++) {
        NSString *key = keys[i];
        NSString *pair = [NSString stringWithFormat:@"%@=%@", key, env[key]];
        envp[i] = strdup(pair.UTF8String);
    }
    struct winsize size = {0};
    size.ws_row = (unsigned short)_rows;
    size.ws_col = (unsigned short)_cols;
    int fd = 0;
    pid_t pid = forkpty(&fd, NULL, NULL, &size);
    if (pid < 0) {
        if (self.onExit) self.onExit();
        return;
    }
    if (pid == 0) {
        execve("/usr/bin/ruby", argv, envp);
        _exit(127);
    }
    for (int i = 0; argv[i]; i++) free(argv[i]);
    free(argv);
    for (NSUInteger i = 0; envp[i]; i++) free(envp[i]);
    free(envp);
    _master = fd;
    _child = pid;
    dispatch_source_t source = dispatch_source_create(DISPATCH_SOURCE_TYPE_READ, (uintptr_t)fd, 0, dispatch_get_global_queue(QOS_CLASS_USER_INTERACTIVE, 0));
    _reader = source;
    __weak TerminalView *weakSelf = self;
    dispatch_source_set_event_handler(source, ^{
        uint8_t buffer[8192];
        ssize_t count = read(fd, buffer, sizeof(buffer));
        if (count > 0) {
            NSData *data = [NSData dataWithBytes:buffer length:(NSUInteger)count];
            dispatch_async(dispatch_get_main_queue(), ^{
                [weakSelf feedBytes:data.bytes length:data.length];
            });
        } else {
            dispatch_source_cancel(source);
        }
    });
    dispatch_source_set_cancel_handler(source, ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            if (weakSelf.onExit) weakSelf.onExit();
        });
    });
    dispatch_resume(source);
}

- (void)stop {
    if (_reader) {
        dispatch_source_cancel(_reader);
        _reader = nil;
    }
    if (_child > 0) {
        kill(_child, SIGTERM);
        _child = -1;
    }
    if (_master >= 0) {
        close(_master);
        _master = -1;
    }
}

- (void)sendText:(NSString *)text {
    if (_master < 0) return;
    NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
    if (data) write(_master, data.bytes, data.length);
}

- (void)keyDown:(NSEvent *)event {
    NSEventModifierFlags flags = event.modifierFlags & NSEventModifierFlagDeviceIndependentFlagsMask;
    NSString *plain = event.charactersIgnoringModifiers ?: @"";
    if ((flags & (NSEventModifierFlagCommand | NSEventModifierFlagControl)) && plain.length == 1) {
        unichar key = [plain characterAtIndex:0];
        if (key == '=' || key == '+') { if (self.onZoom) self.onZoom(2); return; }
        if (key == '-' || key == '_') { if (self.onZoom) self.onZoom(-2); return; }
        if (key == '0') { if (self.onZoom) self.onZoom(0); return; }
    }
    switch (event.keyCode) {
        case 123: [self sendText:@"\033[D"]; return;
        case 124: [self sendText:@"\033[C"]; return;
        case 125: [self sendText:@"\033[B"]; return;
        case 126: [self sendText:@"\033[A"]; return;
        case 51: [self sendText:@"\x7f"]; return;
        case 36: case 76: [self sendText:@"\r"]; return;
        case 53: [self sendText:@"\033"]; return;
        default: break;
    }
    if (event.characters.length) [self sendText:event.characters];
}

- (void)drawRect:(NSRect)dirtyRect {
    [[NSColor blackColor] setFill];
    NSRectFill(self.bounds);
    NSSize cell = [self cellSize];
    NSFont *font = [self font];
    NSDictionary *base = @{NSFontAttributeName: font};
    for (int row = 0; row < _rows; row++) {
        int col = 0;
        while (col < _cols) {
            Cell *start = [self cellAtRow:row col:col];
            int end = col + 1;
            while (end < _cols) {
                Cell *next = [self cellAtRow:row col:end];
                if (next->fg != start->fg || next->bg != start->bg || next->dim != start->dim) break;
                end++;
            }
            NSRect rect = NSMakeRect(col * cell.width, row * cell.height, (end - col) * cell.width, cell.height);
            [[self colorForIndex:start->bg] setFill];
            NSRectFill(rect);
            NSMutableString *text = [NSMutableString string];
            for (int i = col; i < end; i++) {
                [text appendFormat:@"%C", [self cellAtRow:row col:i]->ch];
            }
            NSColor *color = [self colorForIndex:start->fg];
            if (start->dim) color = [color colorWithAlphaComponent:0.55];
            NSMutableParagraphStyle *style = [NSMutableParagraphStyle new];
            style.lineBreakMode = NSLineBreakByClipping;
            NSMutableDictionary *attrs = [base mutableCopy];
            attrs[NSForegroundColorAttributeName] = color;
            attrs[NSParagraphStyleAttributeName] = style;
            [text drawInRect:NSInsetRect(rect, 0, 1) withAttributes:attrs];
            col = end;
        }
    }
    if (_cursorOn && _cursorRow < _rows && _cursorCol < _cols) {
        NSRect rect = NSMakeRect(_cursorCol * cell.width, _cursorRow * cell.height, cell.width, cell.height);
        [[NSColor whiteColor] setFill];
        NSRectFill(rect);
        NSString *ch = [NSString stringWithFormat:@"%C", [self cellAtRow:_cursorRow col:_cursorCol]->ch];
        NSMutableParagraphStyle *style = [NSMutableParagraphStyle new];
        style.lineBreakMode = NSLineBreakByClipping;
        [ch drawInRect:NSInsetRect(rect, 0, 1) withAttributes:@{
            NSFontAttributeName: font,
            NSForegroundColorAttributeName: [NSColor blackColor],
            NSParagraphStyleAttributeName: style
        }];
    }
}

@end

@interface AppDelegate : NSObject <NSApplicationDelegate>
@property (nonatomic, strong) NSWindow *window;
@property (nonatomic, strong) TerminalView *screen;
@property (nonatomic) CGFloat fontSize;
@property (nonatomic) BOOL quitting;
@end

@implementation AppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    self.fontSize = 16;
    [self installMenus];
    TerminalView *screen = [[TerminalView alloc] initWithFrame:NSMakeRect(0, 0, 980, 640)];
    screen.fontSize = self.fontSize;
    __weak AppDelegate *weakSelf = self;
    screen.onExit = ^{
        AppDelegate *self = weakSelf;
        if (!self || self.quitting) return;
        self.quitting = YES;
        [NSApp terminate:nil];
    };
    screen.onZoom = ^(CGFloat delta) {
        AppDelegate *self = weakSelf;
        if (!self) return;
        [self applyFontSize:(delta == 0 ? 16 : self.fontSize + delta)];
    };
    screen.onTitle = ^(NSString *title) {
        AppDelegate *self = weakSelf;
        self.window.title = title.length ? title : @"EZ Organizer";
    };
    self.screen = screen;

    NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 980, 640)
                                                    styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable
                                                      backing:NSBackingStoreBuffered
                                                        defer:NO];
    window.title = @"EZ Organizer";
    window.backgroundColor = [NSColor blackColor];
    window.contentView = screen;
    [window center];
    [window setFrameAutosaveName:@"EZOrganizerWindow"];
    [window makeKeyAndOrderFront:nil];
    [window makeFirstResponder:screen];
    self.window = window;
    [NSApp activateIgnoringOtherApps:YES];

    NSString *script = [[NSBundle mainBundle] pathForResource:@"ez" ofType:nil];
    if (!script) {
        NSAlert *alert = [NSAlert new];
        alert.messageText = @"EZ Organizer";
        alert.informativeText = @"The program file is missing.";
        [alert runModal];
        [NSApp terminate:nil];
        return;
    }
    [screen startScript:script];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender { return YES; }

- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender {
    self.quitting = YES;
    [self.screen stop];
    return NSTerminateNow;
}

- (void)applyFontSize:(CGFloat)size {
    CGFloat next = MIN(34, MAX(11, size));
    CGFloat previous = self.fontSize;
    if (!self.window || !self.screen || next == previous) return;
    self.fontSize = next;
    NSRect before = self.window.frame;
    self.screen.fontSize = next;
    CGFloat factor = next / previous;
    NSRect frame = before;
    NSPoint center = NSMakePoint(NSMidX(frame), NSMidY(frame));
    frame.size.width = MIN(2000, MAX(560, frame.size.width * factor));
    frame.size.height = MIN(1400, MAX(380, frame.size.height * factor));
    frame.origin.x = center.x - frame.size.width / 2;
    frame.origin.y = center.y - frame.size.height / 2;
    [self.window setFrame:frame display:YES];
    [self.screen fit];
}

- (void)zoomIn:(id)sender { [self applyFontSize:self.fontSize + 2]; }
- (void)zoomOut:(id)sender { [self applyFontSize:self.fontSize - 2]; }
- (void)zoomReset:(id)sender { [self applyFontSize:16]; }

- (void)installMenus {
    NSMenu *main = [NSMenu new];
    NSMenuItem *appItem = [NSMenuItem new];
    [main addItem:appItem];
    NSMenu *appMenu = [NSMenu new];
    [appMenu addItemWithTitle:@"About EZ Organizer" action:@selector(orderFrontStandardAboutPanel:) keyEquivalent:@""];
    [appMenu addItem:[NSMenuItem separatorItem]];
    [appMenu addItemWithTitle:@"Quit EZ Organizer" action:@selector(terminate:) keyEquivalent:@"q"];
    appItem.submenu = appMenu;

    NSMenuItem *viewItem = [NSMenuItem new];
    [main addItem:viewItem];
    NSMenu *viewMenu = [[NSMenu alloc] initWithTitle:@"View"];
    [viewMenu addItemWithTitle:@"Bigger" action:@selector(zoomIn:) keyEquivalent:@"="];
    [viewMenu addItemWithTitle:@"Smaller" action:@selector(zoomOut:) keyEquivalent:@"-"];
    [viewMenu addItemWithTitle:@"Actual Size" action:@selector(zoomReset:) keyEquivalent:@"0"];
    viewItem.submenu = viewMenu;
    [NSApp setMainMenu:main];
}

@end

int main(void) {
    @autoreleasepool {
        NSApplication *application = [NSApplication sharedApplication];
        [application setActivationPolicy:NSApplicationActivationPolicyRegular];
        AppDelegate *delegate = [AppDelegate new];
        [application setDelegate:delegate];
        [application run];
    }
    return 0;
}
