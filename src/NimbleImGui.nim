import
  os,
  nimgl/[glfw, opengl, imgui],
  nimgl/imgui/[impl_opengl, impl_glfw],
  ui, cmd, globals

const
  uiConfigName = "imgui.ini" 
  uiConfig = staticRead(uiConfigName)
  windowWidth = 1280'i32
  windowHeight = 800'i32

template checkConfig =
  if not fileExists(uiConfigName):
    var f = open(uiConfigName, fmWrite)
    f.write(uiConfig)
    f.close()

template init =
  checkConfig()
  doAssert glfwInit()

  var width = windowWidth
  var height = windowHeight
  let monitor = glfwGetPrimaryMonitor()
  if monitor != nil:
    let mode = getVideoMode(monitor)
    if mode != nil:
      width = min(windowWidth, mode.width - 80)
      height = min(windowHeight, mode.height - 80)

  GLFWWin = glfwCreateWindow(
    width, height, icon=false, title="Nimble ImGui"
  )

  if monitor != nil:
    let mode = getVideoMode(monitor)
    if mode != nil:
      GLFWWin.setWindowPos(
        (mode.width - width) div 2,
        (mode.height - height) div 2
      )
  GlfwWin.makeContextCurrent()
  doAssert glInit()
  igCreateContext()
  doAssert igGlfwInitForOpenGL(GLFWWin, true)
  doAssert igOpenGL3Init()
  Modules = parseModules()
  Installed = parseInstalled()
  setStyle()
  GLFWWin.setWindowOpacity(DefaultOpacity)

template uiLoop =
  var show = true
  igOpenGL3NewFrame()
  igGlfwNewFrame()
  igNewFrame()

  let
    display = igGetIO().displaySize
    gap = 4.0'f32
    topHeight = display.y * 0.62
    leftWidth = display.x * 0.70
    windowFlags = ImGuiWindowFlags(
      ImGuiWindowFlags.NoMove.int32 or ImGuiWindowFlags.NoResize.int32 or
      ImGuiWindowFlags.NoCollapse.int32
    )
    rightX = leftWidth + gap * 0.5
    logY = topHeight + gap * 0.5

  igSetNextWindowPos(ImVec2(x: gap, y: gap), ImGuiCond.Always)
  igSetNextWindowSize(
    ImVec2(x: leftWidth - gap * 1.5, y: topHeight - gap * 1.5),
    ImGuiCond.Always
  )
  igBegin("Modules", show.addr, windowFlags)
  uiModules()
  igEnd()

  igSetNextWindowPos(ImVec2(x: rightX, y: gap), ImGuiCond.Always)
  igSetNextWindowSize(
    ImVec2(x: display.x - rightX - gap, y: topHeight - gap * 1.5),
    ImGuiCond.Always
  )
  igBegin("Installed Modules", flags = windowFlags)
  uiInstalledModules()
  igEnd()

  igSetNextWindowPos(ImVec2(x: gap, y: logY), ImGuiCond.Always)
  igSetNextWindowSize(
    ImVec2(x: display.x - gap * 2, y: display.y - logY - gap),
    ImGuiCond.Always
  )
  igBegin("Log", flags = windowFlags)
  uiLog()
  igEnd()

  igRender()
  igOpenGL3RenderDrawData(igGetDrawData())
  if not show: 
    GLFWWin.setWindowShouldClose(true)

proc main =
  init()
  while not GLFWWin.windowShouldClose():
    glfwPollEvents()
    glClear(GL_COLOR_BUFFER_BIT)
    uiLoop()
    GLFWWin.swapBuffers()

when isMainModule:
  main()
