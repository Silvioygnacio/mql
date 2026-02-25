# Screener de patrones chartistas (MQL5)

Se convirtió el desarrollo a **formato MQL5** con un indicador (`pattern_screener.mq5`) que escanea automáticamente:

- **Cambio/reversión:** Doble techo, doble suelo, Hombro-Cabeza-Hombro, cuña alcista, cuña bajista.
- **Continuación:** cuña bajista con implicación alcista, cuña alcista con implicación bajista, rectángulo alcista, rectángulo bajista, banderín alcista, banderín bajista.
- **Bilaterales:** triángulo ascendente, triángulo descendente y triángulo simétrico.

Incluye los activos solicitados:

`EURUSD, GBPUSD, USDJPY, USDCHF, AUDUSD, NZDUSD, USDCAD, US30.cash, US500.cash, NAS100.cash, GER40.cash, UK100.cash, JPN225.cash, AUS200.cash`

Y los periodos solicitados:

- `1H`
- `4H`
- `Diario`

## Enlace para abrir gráfico en ventana de gráfico

La columna **Enlace gráfico** se implementa como un botón **"Abrir gráfico"** por cada fila.
Al hacer clic en el botón, el indicador ejecuta `ChartOpen(symbol, timeframe)` y abre una nueva ventana con ese activo y periodo.

## Uso

1. Copia `pattern_screener.mq5` en `MQL5/Indicators/`.
2. Compila en MetaEditor.
3. Añade el indicador a cualquier gráfico.
4. El panel mostrará Activo, Periodo, Patrones detectados y botón de apertura de gráfico.

## Nota importante de símbolos

Algunos brokers usan nombres distintos para índices (`US30.cash`, etc.) o prefijos/sufijos.
Si alguna fila muestra "Sin datos", ajusta el símbolo al naming de tu broker.
