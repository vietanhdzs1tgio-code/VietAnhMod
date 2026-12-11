#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#include <substrate.h>
#include <dlfcn.h>

extern "C" {
    typedef struct lua_State lua_State;
    lua_State* luaL_newstate(void);
    int luaL_loadstring(lua_State *L, const char *s);
    int lua_pcall(lua_State *L, int nargs, int nresults, int errfunc);
}

lua_State *GlobalLuaState = NULL;

bool ExecuteLuau(NSString *script) {
    if (!GlobalLuaState) {
        NSLog(@"[RobloxExec] Lỗi: Chưa lấy được Lua State.");
        return false;
    }
    const char *code = [script UTF8String];
    int status = luaL_loadstring(GlobalLuaState, code);
    if (status != 0) {
        NSLog(@"[RobloxExec] Lỗi cú pháp.");
        return false;
    }
    status = lua_pcall(GlobalLuaState, 0, 0, 0);
    if (status != 0) {
        NSLog(@"[RobloxExec] Lỗi runtime.");
        return false;
    }
    return true;
}

@interface ExecutorMenu : UIViewController
@property (nonatomic, strong) UITextView *textView;
+ (void)show;
@end

@implementation ExecutorMenu

+ (void)show {
    dispatch_async(dispatch_get_main_queue(), ^{
        ExecutorMenu *vc = [[ExecutorMenu alloc] init];
        UIWindow *window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
        window.windowLevel = UIWindowLevelAlert + 1;
        window.rootViewController = vc;
        window.backgroundColor = [UIColor clearColor];
        [window makeKeyAndVisible];
    });
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.7];
    
    UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(20, 100, self.view.bounds.size.width - 40, 350)];
    panel.backgroundColor = [UIColor darkGrayColor];
    panel.layer.cornerRadius = 15;
    [self.view addSubview:panel];
    
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(15, 15, panel.bounds.size.width - 30, 30)];
    title.text = @"Roblox Executor - outcome";
    title.textColor = [UIColor greenColor];
    title.font = [UIFont boldSystemFontOfSize:18];
    [panel addSubview:title];
    
    self.textView = [[UITextView alloc] initWithFrame:CGRectMake(15, 60, panel.bounds.size.width - 30, 200)];
    self.textView.backgroundColor = [UIColor blackColor];
    self.textView.textColor = [UIColor whiteColor];
    self.textView.font = [UIFont fontWithName:@"Menlo" size:14];
    self.textView.text = @"-- Nhập script Luau vào đây\nprint('Hello from outcome!')";
    [panel addSubview:self.textView];
    
    UIButton *runBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    runBtn.frame = CGRectMake(15, 280, panel.bounds.size.width - 30, 50);
    runBtn.backgroundColor = [UIColor colorWithRed:0.0 green:0.5 blue:0.0 alpha:1.0];
    [runBtn setTitle:@"EXECUTE" forState:UIControlStateNormal];
    [runBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    runBtn.titleLabel.font = [UIFont boldSystemFontOfSize:18];
    runBtn.layer.cornerRadius = 10;
    [runBtn addTarget:self action:@selector(onRun) forControlEvents:UIControlEventTouchUpInside];
    [panel addSubview:runBtn];
}

- (void)onRun {
    if (ExecuteLuau(self.textView.text)) {
        NSLog(@"[RobloxExec] Thực thi thành công.");
    } else {
        NSLog(@"[RobloxExec] Thực thi thất bại.");
    }
}
@end

static lua_State* (*orig_luaL_newstate)(void);
static lua_State* my_luaL_newstate(void) {
    lua_State *L = orig_luaL_newstate();
    if (L && !GlobalLuaState) {
        GlobalLuaState = L;
        NSLog(@"[RobloxExec] Đã lấy được Lua State: %p", L);
    }
    return L;
}

__attribute__((constructor))
static void init() {
    void *handle = dlopen(NULL, RTLD_LAZY);
    void *sym = dlsym(handle, "luaL_newstate");
    if (sym) {
        MSHookFunction(sym, (void*)my_luaL_newstate, (void**)&orig_luaL_newstate);
    } else {
        NSLog(@"[RobloxExec] Không tìm thấy hàm luaL_newstate.");
    }
    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [ExecutorMenu show];
    });
}
