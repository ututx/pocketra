#!/usr/bin/env python3
"""CI 辅助：把发布签名配置写进 Android 导出预设。"""
import re
import sys

path = sys.argv[1] if len(sys.argv) > 1 else "game/export_presets.cfg"
entries = [
    ("keystore/release", "res://release.keystore"),
    ("keystore/release_user", "dsh"),
    ("keystore/release_password", "dshpass"),
]
s = open(path, encoding="utf-8").read()
for key, value in entries:
    line = f'{key}="{value}"'
    if re.search(rf"^{re.escape(key)}=", s, re.M):
        s = re.sub(rf"^{re.escape(key)}=.*$", line, s, flags=re.M)
    else:
        s = s.replace("gradle_build/export_format=0", "gradle_build/export_format=0\n" + line, 1)
open(path, "w", encoding="utf-8").write(s)
print("keystore 配置已写入", path)
