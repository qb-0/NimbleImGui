import 
  osproc, strscans, strutils, globals

const
  base = "nimble"
  opts = {poUsePath, poStdErrToStdOut}
  cmds = (
    update: @["update"],
    install: @["install", "-y"],
    list: @["list"],
    installed: @["list", "--installed", "--ver"],
    uninstall: @["uninstall", "-y"]
  )

proc updateModules* =
  var
    p = startProcess(base, "", cmds.update, options=opts)
    (lines, exCode) = p.readLines()
  
  NimbleLog.add(lines)

  if exCode == 0: 
    Log.add("Successfully updated modules") 
  else: 
    Log.add("Failed to update modules")

proc installModule*(m: string) =
  Log.add("Installing " & m)
  var 
    p = startProcess(base, "", cmds.install & m, options=opts)
    (lines, exCode) = p.readLines()

  NimbleLog.add(lines)

  if exCode == 0: 
    Log.add("Successfully (re)installed " & m) 
  else: 
    Log.add("Failed to install " & m)

proc dependencyName(lines: seq[string]): string =
  for l in lines:
    let line = l.strip()
    if line.len <= 3 or not line.startsWith("...") or
       line.startsWith("... depend"):
      continue
    let entry = line[3 .. ^1].strip()
    for im in Installed:
      if entry == im.name or entry.startsWith(im.name & "-"):
        return im.name
    if entry.len > 0:
      return entry

proc uninstallModule*(m: string) =
  Log.add("Uninstalling " & m)
  var 
    p = startProcess(base, "", cmds.uninstall & m, options=opts)
    (lines, exCode) = p.readLines()

  NimbleLog.add(lines)

  if exCode == 0: 
    Log.add("Successfully uninstalled " & m)
  else:
    let dep = dependencyName(lines)
    if dep.len > 0:
      Log.add("Failed to uninstall " & m & ": required by " & dep)
    else:
      Log.add("Failed to uninstall " & m)

proc parseModules*: seq[Module] =
  var 
    p = startProcess(base, "", cmds.list, options=opts)
    (lines, exCode) = p.readLines()
    m: Module

  NimbleLog.add(lines)

  if exCode == 0:
    for l in lines:
      discard scanf(l, "$w*:$.", m.name)
      discard scanf(l, "$surl:$s$* ", m.url)
      discard scanf(l, "$sdescription:$s$*$.", m.descr)
      discard scanf(l, "$slicense:$s$*$.", m.license)
      if scanf(l, "$swebsite:$s$*$.", m.website):
        result.add(m)
        m = Module()
    Log.add("Load module list")
  else:
    Log.add("Failed to parse module list")

proc parseInstalled*: seq[InstalledModule] =
  var 
    p = startProcess(base, "", cmds.installed, options=opts)
    (lines, exCode) = p.readLines()

  NimbleLog.add(lines)

  if exCode == 0:
    var last = -1
    for l in lines:
      let line = l.strip()
      if line.len == 0 or
         line.startsWith("Package list format:") or
         line == "{PackageName}" or
         "{Version}" in line:
        continue

      if line.startsWith("└"):
        let at = line.find('@')
        if at >= 0 and last >= 0:
          var stop = line.find(' ', at + 1)
          if stop < 0:
            stop = line.len
          result[last].version = line[at + 1 ..< stop]
        continue

      var im: InstalledModule
      let marker = line.find("  [")
      if marker >= 0 and line.endsWith("]"):
        im.name = line[0 ..< marker].strip()
        im.version = line[marker + 3 ..< line.len - 1]
      else:
        if ' ' in line or '\t' in line:
          continue
        im.name = line

      result.add(im)
      last = result.high

    for im in mitems(result):
      for m in Modules:
        if m.name == im.name:
          im.descr = m.descr
    Log.add("Load installed module list")
  else:
    Log.add("Failed to parse installed module list")
