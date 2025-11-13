@echo off
setlocal enabledelayedexpansion

REM ===============================
REM  Caminhos
REM ===============================
set PROJECT_DIR=%~dp0..
set README=%PROJECT_DIR%\README.md
set JTL=%PROJECT_DIR%\results\resultados.jtl

cd %PROJECT_DIR%

echo 🔄 Limpando pastas...
rmdir /s /q results 2>nul
rmdir /s /q dashboard 2>nul
mkdir results
mkdir dashboard

echo 🚀 Executando teste...
jmeter -n -t blazedemo.jmx -l results\resultados.jtl -e -o dashboard

REM ===============================
REM  Coletar Métricas do CSV
REM ===============================

for /f "tokens=1-7 delims=/: " %%a in ("%date% %time%") do (
    set EXEC_TIME=%%a/%%b/%%c %%d:%%e
)

REM Remover header e processar linhas
set TOTAL_REQ=0
set ERRORS=0
set "TMPFILE=%PROJECT_DIR%\results\tmp_times.txt"
del "%TMPFILE%" 2>nul

for /f "skip=1 tokens=1-17 delims=," %%a in (%JTL%) do (
    REM Contar requisições
    set /a TOTAL_REQ+=1

    REM success está na coluna 8
    if "%%h"=="false" set /a ERRORS+=1

    REM coluna 2 = elapsed (tempo de resposta)
    echo %%b>>"%TMPFILE%"

    REM timestamps (coluna 1)
    if not defined FIRST_TS set FIRST_TS=%%a
    set LAST_TS=%%a
)

REM ===============================
REM  Calcular P90
REM ===============================
sort "%TMPFILE%" > "%TMPFILE%.sorted"
set /a P90_LINE=(TOTAL_REQ*90)/100
if %P90_LINE% LSS 1 set P90_LINE=1

set LINECOUNT=0
for /f "usebackq" %%x in ("%TMPFILE%.sorted") do (
    set /a LINECOUNT+=1
    if !LINECOUNT!==%P90_LINE% (
        set RAW_P90=%%x
    )
)

set /a P90_MS=%RAW_P90%
set /a P90_SEC=%P90_MS%/1000

REM ===============================
REM  Throughput
REM ===============================
set /a DURATION_MS=LAST_TS-FIRST_TS
if %DURATION_MS% LEQ 0 set DURATION_MS=1

powershell -command "$tps = %TOTAL_REQ% / (%DURATION_MS%/1000); '{0:N2}' -f $tps" > "%PROJECT_DIR%\results\tps.txt"
set /p REAL_TPS=<"%PROJECT_DIR%\results\tps.txt"

REM ===============================
REM  Status
REM ===============================
set STATUS=REPROVADO

powershell -command "if (%REAL_TPS% -ge 70 -and %P90_SEC% -lt 2) { exit 0 } else { exit 1 }"
if %errorlevel%==0 set STATUS=APROVADO

REM ===============================
REM  Recriar README
REM ===============================

echo 📝 Recriando README...

(
echo # Teste de Performance - BlazeDemo
echo Documento elaborado por: Fernanda Prado
echo Execucao realizada em macOS – Novembro/2025
echo.
echo ---
echo.
echo # Visao Geral do Teste
echo Este projeto disponibiliza um pacote completo para execucao de um teste de performance ponta a ponta sobre o fluxo de compra do site BlazeDemo.
echo O objetivo do teste e avaliar:
echo - Comportamento do sistema sob carga
echo - Estabilidade do fluxo completo
echo - Latencia, throughput e taxa de erros
echo - Capacidade de atendimento simultaneo
echo - Possiveis gargalos ou degradacoes de desempenho
echo.
echo A arquitetura do projeto foi desenvolvida para ser reprodutivel e multiplataforma, com geracao automatica de metricas e dashboard HTML.
echo.
echo ---
echo.
echo # Criterios Formais de Aprovacao
echo ## Aprovado se:
echo - P90 menor ou igual a 2 segundos
echo - Latencia media menor ou igual a 1,5 segundos
echo - Throughput maior ou igual a 70 requisicoes por segundo
echo - Taxa de erros menor ou igual a 1 por cento
echo - Sem quedas bruscas de throughput
echo - Comportamento estavel com 250 usuarios simultaneos
echo.
echo ## Reprovado se:
echo - P90 acima de 2 segundos
echo - Throughput abaixo de 70 req/s
echo - Erros acima de 1 por cento
echo - Queda acentuada de desempenho
echo - Aumento continuo da latencia
echo.
echo ---
echo.
echo # Ferramentas Necessarias
echo macOS:
echo - Java 17
echo - JMeter 5.6.2
echo.
echo Windows:
echo - Java 17
echo - JMeter 5.6.2
echo.
echo ---
echo.
echo # Execucao
echo macOS / Linux:
echo chmod +x scripts/run_unix.sh
echo ./scripts/run_unix.sh
echo.
echo Windows:
echo scripts\run_windows.bat
echo.
echo Dashboard final:
echo dashboard/index.html
echo.
echo ---
echo.
echo # Resultados da Ultima Execucao
echo Atualizado automaticamente em: **%EXEC_TIME%**
echo.
echo ^| Metrica ^| Valor ^|
echo ^|--------^|-------^|
echo ^| Threads simultaneos ^| 250 ^|
echo ^| Requisicoes totais ^| %TOTAL_REQ% ^|
echo ^| Erros ^| %ERRORS% ^|
echo ^| Percentil 90 ^| %P90_SEC%s ^|
echo ^| Throughput real ^| %REAL_TPS% req/s ^|
echo ^| Status ^| %STATUS% ^|
echo.
echo ---
echo.
echo # Cenario Simulado
echo Fluxo completo executado:
echo 1. Pagina inicial
echo 2. Selecao de rota
echo 3. Selecao de voo
echo 4. Finalizacao da compra
echo.
echo Parametros utilizados:
echo - 250 usuarios simultaneos
echo - 20 segundos de ramp up
echo - 10 iteracao por usuario
echo.
echo ---
) > "%README%"
echo ✅ README atualizado!
echo 📊 Dashboard: dashboard/index.html
pause