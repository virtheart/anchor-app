import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow, NSWindowDelegate {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    self.delegate = self

    // 桌面端按横屏开窗：设计稿 402 × 874 是竖屏画布，桌面用横向比例更自然。
    let contentSize = NSSize(width: 1200, height: 760)
    self.setContentSize(contentSize)
    // 最小尺寸按窄屏放开：拖到 900 以下时 Flutter 会自动切回移动端竖屏布局，
    // 所以这里不能锁死宽度，否则用户无法把窗口拉成竖屏。
    self.contentMinSize = NSSize(width: 420, height: 540)
    self.center()

    // 无边框：标题栏透明 + 隐藏标题文字，内容延伸到标题栏下方。
    // 交通灯按钮保留（否则无法关闭 / 最小化），Flutter 侧留出顶部内边距避让。
    self.titlebarAppearsTransparent = true
    self.titleVisibility = .hidden
    self.styleMask.insert(.fullSizeContentView)
    self.isMovableByWindowBackground = true

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }

  func windowDidResize(_ notification: Notification) {
    // 与 Flutter 的 useDesktopLayout 阈值保持一致：窄于 900 时落回手机竖屏布局。
    // 手机布局按 402 × 874 设计稿绘制，加上 30pt 无边框交通灯让位 = 904。
    // 太矮会让底部导航压住内容，太高又只剩一条空白，所以这个形态把高度锁在 904；
    // 宽度不锁，否则拉回桌面布局会被卡住。
    let contentWidth = self.contentRect(forFrameRect: self.frame).width
    if contentWidth < 900 {
      self.contentMinSize = NSSize(width: 420, height: 904)
      self.contentMaxSize = NSSize(width: 10000, height: 904)
    } else {
      self.contentMinSize = NSSize(width: 420, height: 540)
      self.contentMaxSize = NSSize(width: 10000, height: 10000)
    }
  }
}
