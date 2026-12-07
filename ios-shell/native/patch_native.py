#!/usr/bin/env python3
"""Point the Capacitor storyboard at our MainViewController subclass so the
local StoreKit plugin gets registered without touching project.pbxproj."""
import glob
import re
import sys

paths = glob.glob("ios-shell/ios/App/App/Base.lproj/Main.storyboard")
if not paths:
    paths = glob.glob("ios-shell/ios/App/App/**/Main.storyboard", recursive=True)
if not paths:
    sys.exit("Main.storyboard not found")

p = paths[0]
s = open(p, encoding="utf-8").read()
before = s

# Only rewrite the tag that instantiates CAPBridgeViewController.
s = re.sub(
    r'(<viewController[^>]*?)customClass="CAPBridgeViewController"([^>]*?)customModule="Capacitor"([^>]*?>)',
    r'\1customClass="MainViewController"\2customModule="App"\3',
    s,
)
if s == before:
    # attribute order can differ; fall back to a blank class swap
    s = before.replace('customClass="CAPBridgeViewController"', 'customClass="MainViewController"')
    s = s.replace('customModule="Capacitor"', 'customModule="App"')

open(p, "w", encoding="utf-8").write(s)
print("patched", p)
for line in s.splitlines():
    if "MainViewController" in line or "customClass=" in line:
        print("  ", line.strip()[:200])
