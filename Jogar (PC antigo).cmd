@echo off
rem PC antigo ou sem Vulkan: usa o renderizador de compatibilidade (mais lento com muitos bonecos, mas roda em quase tudo).
start "Horizontes" "%~dp0..\horizontes\tools\godot\Godot_v4.6-stable_win64.exe" --path "%~dp0." --rendering-method gl_compatibility
