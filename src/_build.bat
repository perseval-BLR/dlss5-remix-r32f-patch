@echo off
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul
cd /d "C:\Users\User\AppData\Local\Temp\claude\D--ai-projects-Project-Chatbox\195b60e2-1518-468f-bcfb-3b1795aa89ac\scratchpad\dlss5-bridge\src"
echo === rc version.rc ===
rc /nologo version.rc
echo === cl compile ===
cl /nologo /LD /EHsc /O2 /MT /std:c++17 dlss5-bridge.cpp /link /OUT:dlss5-bridge.addon64 version.res kernel32.lib user32.lib advapi32.lib
echo === exit %errorlevel% ===
