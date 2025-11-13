#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
README="$PROJECT_DIR/README.md"
JTL="$PROJECT_DIR/results/resultados.jtl"

cd "$PROJECT_DIR"

echo "🔄 Limpando pastas..."
rm -rf results dashboard
mkdir results dashboard

echo "🚀 Executando teste..."
jmeter -n -t blazedemo.jmx -l results/resultados.jtl -e -o dashboard

EXEC_TIME=$(date +"%d/%m/%Y %H:%M")

DATA=$(tail -n +2 "$JTL")
TOTAL_REQ=$(echo "$DATA" | wc -l | tr -d ' ')
ERRORS=$(echo "$DATA" | awk -F',' '$8=="false"' | wc -l | tr -d ' ')
TIMES=$(echo "$DATA" | awk -F',' '{print $2}')

P90=$(echo "$TIMES" | sort -n | awk '
{
  arr[NR]=$1
}
END {
  idx=int(NR*0.90)
  if (idx < 1) idx=1
  printf "%.2f", arr[idx]/1000
}')

START=$(echo "$DATA" | head -n 1 | awk -F',' '{print $1}')
END=$(echo "$DATA" | tail -n 1 | awk -F',' '{print $1}')

DURATION_MS=$((END - START))
[ "$DURATION_MS" -le 0 ] && DURATION_MS=1

DURATION_SEC=$(echo "$DURATION_MS / 1000" | bc -l)
REAL_TPS=$(echo "$TOTAL_REQ / $DURATION_SEC" | bc -l | awk '{printf "%.2f", $0}')

STATUS="REPROVADO"
if (( $(echo "$REAL_TPS >= 250" | bc -l) )) && (( $(echo "$P90 < 2" | bc -l) )); then
  STATUS="APROVADO"
fi

echo "📝 Recriando README..."

cat <<EOF > "$README"
# Teste de Performance - BlazeDemo
Documento elaborado por: Fernanda Prado  
Execucao realizada em macOS – Novembro/2025

---

# Visao Geral do Teste

Este projeto disponibiliza um pacote completo para execucao de um teste de performance ponta a ponta sobre o fluxo de compra do site BlazeDemo.

O objetivo do teste e avaliar:

- Comportamento do sistema sob carga
- Estabilidade do fluxo completo
- Latencia, throughput e taxa de erros
- Capacidade de atendimento simultaneo
- Possiveis gargalos ou degradacoes de desempenho

A arquitetura do projeto foi desenvolvida para ser reprodutivel, automatizada e multiplataforma, permitindo execucao em macOS, Windows e Linux, com geracao automatica de metricas e dashboard HTML.

---

# Criterios Formais de Aprovacao

## Aprovado se:
- P90 menor ou igual a 2 segundos
- Latencia media menor ou igual a 1,5 segundos
- Throughput maior ou igual a 70 requisicoes por segundo
- Taxa de erros menor ou igual a 1 por cento
- Sem quedas bruscas de throughput
- Comportamento estavel com 250 usuarios simultaneos

## Reprovado se:
- P90 acima de 2 segundos
- Throughput abaixo de 70 req/s
- Erros acima de 1 por cento
- Instabilidade ou queda acentuada de desempenho
- Aumento continuo da latencia

---

# Ferramentas Necessarias

## macOS
Obrigatorio:
- Java 17  
- JMeter 5.6.2  

## Windows
Obrigatorio:
- Java 17  
- JMeter 5.6.2  

---

# Execucao

## macOS / Linux:
chmod +x scripts/run_unix.sh  
./scripts/run_unix.sh  

## Windows:
scripts\\run_windows.bat  

Ambos os scripts realizam automaticamente:

- limpeza da pasta results  
- execucao Non GUI do JMeter  
- geracao do arquivo resultados.jtl  
- criacao do dashboard HTML  
- atualizacao automatica desta secao  

Dashboard final:
dashboard/index.html

---

# Resultados da Ultima Execucao
Atualizado automaticamente em: **$EXEC_TIME**

| Metrica | Valor |
|--------|-------|
| Threads simultaneos | 250 |
| Requisicoes totais | $TOTAL_REQ |
| Erros | $ERRORS |
| Percentil 90 | ${P90}s |
| Throughput real | ${REAL_TPS} req/s |
| Status | $STATUS |

---

# Cenario Simulado

Fluxo completo executado:

1. Pagina inicial  
2. Selecao de rota  
3. Selecao de voo  
4. Finalizacao da compra  

Parametros utilizados:

- 250 usuarios simultaneos  
- 20 segundos de ramp up  
- 10 iteracao por usuario  

---
EOF


echo "✅ README atualizado!"
echo "📊 Dashboard: dashboard/index.html"