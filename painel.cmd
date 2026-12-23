@echo off
rem Abre o painel da fabrica em http://127.0.0.1:5090 (somente leitura). Feche esta janela para parar.
cd /d "%~dp0"
start "" "http://127.0.0.1:5090"
dotnet run painel\painel.cs -- "%~dp0."
