@echo off
rem instalar.cmd - liga a fabrica ao Claude Code (duplo clique ou: .\instalar.cmd  |  .\instalar.cmd --remover)
setlocal
set "GITBASH=%ProgramFiles%\Git\bin\bash.exe"
if not exist "%GITBASH%" set "GITBASH=%ProgramFiles(x86)%\Git\bin\bash.exe"
if not exist "%GITBASH%" set "GITBASH=%LocalAppData%\Programs\Git\bin\bash.exe"
if not exist "%GITBASH%" (
  echo Git Bash nao encontrado. Instale o Git for Windows: winget install --id Git.Git -e
  pause
  exit /b 1
)
"%GITBASH%" "%~dp0bin\instalar.sh" %*
set "RC=%ERRORLEVEL%"
echo.
if "%~1"=="" pause
exit /b %RC%
