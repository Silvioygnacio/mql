# ScreenerPanel.mq5 (MetaTrader 5)

Implementación en **MQL5** de un panel screener con:

- Lista de activos solicitados.
- Columna de **Fuerza**.
- Bloque **Tendencial** (5M, 1H, 4H, 1D).
- Bloque **Fibonacci** (1H, 4H, 1D) con niveles clave (23.6%, 38.2%, 50%, 61.8%, 78.6%, 100%).
- Bloque **RSI extremo** (1M, 5M, 1H, 4H, 1D) con sobrecompra/sobreventa.
- Bloque **Velas** (1M, 5M, 1H, 4H, 1D) con detección envolvente/rechazo.
- Botón por activo para abrir gráfico.
- Soporte de plantilla personalizada (`InpTemplateName`).
- Al abrir gráfico, dibuja patrón detectado (línea de tendencia, fibo y texto de contexto).

## Uso

1. Copia `ScreenerPanel.mq5` a `MQL5/Experts/`.
2. Compila desde MetaEditor.
3. Arrastra el EA a un gráfico.
4. Configura:
   - `InpTemplateName` (ej: `MiPlantilla.tpl`)
   - `InpRefreshSeconds`

## Nota

Los símbolos `*.cash` dependen del broker. Si el nombre varía, ajusta el array `ASSETS` en el código.
