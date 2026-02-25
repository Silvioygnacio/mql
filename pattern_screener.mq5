#property strict
#property indicator_chart_window
#property indicator_plots 0

input int    InpPivotLookback       = 3;
input double InpDoubleTolerancePct  = 0.60;
input double InpMinSwingPct         = 1.00;
input int    InpTrendEmaLen         = 200;
input int    InpStructureLen        = 40;
input bool   InpShowOnlyMatches     = false;
input int    InpRefreshSeconds      = 15;

string gSymbols[] = {
   "EURUSD","GBPUSD","USDJPY","USDCHF","AUDUSD","NZDUSD","USDCAD",
   "US30.cash","US500.cash","NAS100.cash","GER40.cash","UK100.cash","JPN225.cash","AUS200.cash"
};
ENUM_TIMEFRAMES gTFs[] = {PERIOD_H1, PERIOD_H4, PERIOD_D1};
string gTFLabels[] = {"1H", "4H", "Diario"};

#define P_DOUBLE_TOP               (1<<0)
#define P_DOUBLE_BOTTOM            (1<<1)
#define P_HEAD_SHOULDERS           (1<<2)
#define P_RISING_WEDGE             (1<<3)
#define P_FALLING_WEDGE            (1<<4)
#define P_CONT_FALLING_WEDGE_BULL  (1<<5)
#define P_CONT_RISING_WEDGE_BEAR   (1<<6)
#define P_BULL_RECT                (1<<7)
#define P_BEAR_RECT                (1<<8)
#define P_BULL_PENNANT             (1<<9)
#define P_BEAR_PENNANT             (1<<10)
#define P_ASC_TRIANGLE             (1<<11)
#define P_DESC_TRIANGLE            (1<<12)
#define P_SYM_TRIANGLE             (1<<13)

int gRows = 0;
string gRowSymbol[128];
ENUM_TIMEFRAMES gRowTF[128];

int OnInit()
{
   EventSetTimer(InpRefreshSeconds);
   DrawHeader();
   RefreshScreener();
   return(INIT_SUCCEEDED);
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   ObjectsDeleteAll(0, "ps_");
}

void OnTimer()
{
   RefreshScreener();
}

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
   if(id != CHARTEVENT_OBJECT_CLICK)
      return;

   if(StringFind(sparam, "ps_btn_") == 0)
   {
      int row = (int)StringToInteger(StringSubstr(sparam, 7));
      if(row >= 0 && row < gRows)
      {
         long newChart = ChartOpen(gRowSymbol[row], gRowTF[row]);
         if(newChart == 0)
            Print("No se pudo abrir gráfico para ", gRowSymbol[row], " ", EnumToString(gRowTF[row]));
      }
   }
}

void DrawHeader()
{
   DrawLabel("ps_head_symbol", 10, 20, "Activo", clrWhite, 9, true);
   DrawLabel("ps_head_tf",     150,20, "Periodo", clrWhite, 9, true);
   DrawLabel("ps_head_pattern",240,20, "Patrones detectados", clrWhite, 9, true);
   DrawLabel("ps_head_link",   830,20, "Enlace gráfico", clrWhite, 9, true);
}

void RefreshScreener()
{
   int row = 0;
   for(int i = 0; i < ArraySize(gSymbols); i++)
   {
      string symbol = gSymbols[i];
      for(int j = 0; j < ArraySize(gTFs); j++)
      {
         ENUM_TIMEFRAMES tf = gTFs[j];
         int mask = DetectMask(symbol, tf);
         bool hasPattern = (mask > 0);
         bool noData = (mask < 0);

         if(InpShowOnlyMatches && (!hasPattern || noData))
            continue;

         string patterns = noData ? "Sin datos (revisa ticker en tu broker)" : MaskToText(mask);
         DrawRow(row, symbol, gTFLabels[j], patterns, hasPattern && !noData);
         gRowSymbol[row] = symbol;
         gRowTF[row] = tf;
         row++;
      }
   }

   for(int k = row; k < gRows; k++)
      ClearRow(k);

   gRows = row;
}

void DrawRow(const int row, const string symbol, const string tfLabel, const string patterns, const bool matched)
{
   int y = 45 + row * 20;
   color col = matched ? clrLime : clrSilver;
   DrawLabel("ps_sym_" + IntegerToString(row), 10, y, symbol, col, 8, false);
   DrawLabel("ps_tf_" + IntegerToString(row), 150, y, tfLabel, col, 8, false);
   DrawLabel("ps_pat_" + IntegerToString(row), 240, y, patterns, col, 8, false);
   DrawButton("ps_btn_" + IntegerToString(row), 830, y - 2, 130, 18, "Abrir gráfico");
}

void ClearRow(const int row)
{
   ObjectDelete(0, "ps_sym_" + IntegerToString(row));
   ObjectDelete(0, "ps_tf_" + IntegerToString(row));
   ObjectDelete(0, "ps_pat_" + IntegerToString(row));
   ObjectDelete(0, "ps_btn_" + IntegerToString(row));
}

void DrawLabel(const string name, const int x, const int y, const string text, const color col, const int size, const bool bold)
{
   if(ObjectFind(0, name) < 0)
      ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);

   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_COLOR, col);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, size);
   ObjectSetString(0, name, OBJPROP_TEXT, text);
   ObjectSetString(0, name, OBJPROP_FONT, bold ? "Arial Bold" : "Arial");
   ObjectSetInteger(0, name, OBJPROP_BACK, false);
}

void DrawButton(const string name, const int x, const int y, const int w, const int h, const string text)
{
   if(ObjectFind(0, name) < 0)
      ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0);

   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clrAqua);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, clrBlack);
   ObjectSetString(0, name, OBJPROP_TEXT, text);
}

int DetectMask(const string symbol, const ENUM_TIMEFRAMES tf)
{
   MqlRates rates[];
   int barsNeed = MathMax(InpTrendEmaLen + 60, InpStructureLen + 80);
   int copied = CopyRates(symbol, tf, 0, barsNeed, rates);
   if(copied < MathMax(InpStructureLen + 30, 120))
      return -1;

   ArraySetAsSeries(rates, true);

   int mask = 0;
   double tol = InpDoubleTolerancePct / 100.0;
   double swing = InpMinSwingPct / 100.0;

   double h1, h2, h3, l1, l2, l3;
   bool pivOk = GetRecentPivots(rates, copied, h1, h2, h3, l1, l2, l3);

   if(pivOk)
   {
      bool doubleTop = (MathAbs(h1 - h2) / MathMax(h2, _Point) <= tol) && ((MathMin(h1, h2) - l1) / MathMax(l1, _Point) >= swing);
      bool doubleBottom = (MathAbs(l1 - l2) / MathMax(l2, _Point) <= tol) && ((h1 - MathMax(l1, l2)) / MathMax(MathMax(l1, l2), _Point) >= swing);
      bool hs = (h2 > h1 && h2 > h3 && MathAbs(h1 - h3) / MathMax(h2, _Point) <= tol * 2.0 && rates[0].close < MathMin(l1, l2));

      if(doubleTop) mask |= P_DOUBLE_TOP;
      if(doubleBottom) mask |= P_DOUBLE_BOTTOM;
      if(hs) mask |= P_HEAD_SHOULDERS;
   }

   double slopeHigh, slopeLow;
   bool converging = GetStructureSlopes(rates, copied, InpStructureLen, slopeHigh, slopeLow);

   bool risingWedge = (slopeHigh > 0 && slopeLow > 0 && slopeLow > slopeHigh && converging);
   bool fallingWedge = (slopeHigh < 0 && slopeLow < 0 && slopeLow > slopeHigh && converging);
   if(risingWedge) mask |= P_RISING_WEDGE;
   if(fallingWedge) mask |= P_FALLING_WEDGE;

   double ema = CalcEMA(rates, copied, InpTrendEmaLen);
   bool upTrend = rates[0].close > ema;
   bool downTrend = rates[0].close < ema;

   if(fallingWedge && upTrend) mask |= P_CONT_FALLING_WEDGE_BULL;
   if(risingWedge && downTrend) mask |= P_CONT_RISING_WEDGE_BEAR;

   int rectLen = MathMax(20, InpStructureLen);
   double top = HighestHigh(rates, rectLen);
   double bot = LowestLow(rates, rectLen);
   double rectHeightPct = (top - bot) / MathMax(rates[0].close, _Point);
   bool rectangleBase = rectHeightPct < 0.035;
   if(rectangleBase && rates[0].close > HighestHighShifted(rates, rectLen, 1) && upTrend) mask |= P_BULL_RECT;
   if(rectangleBase && rates[0].close < LowestLowShifted(rates, rectLen, 1) && downTrend) mask |= P_BEAR_RECT;

   double atr = CalcATR(rates, copied, 14);
   int pennantLen = 12;
   int poleLen = 20;
   if(copied > pennantLen + poleLen + 2)
   {
      double bullPole = rates[pennantLen].close / MathMax(rates[pennantLen + poleLen].close, _Point) - 1.0;
      double bearPole = rates[pennantLen + poleLen].close / MathMax(rates[pennantLen].close, _Point) - 1.0;
      double pennantRange = HighestHigh(rates, pennantLen) - LowestLow(rates, pennantLen);
      bool tightPennant = pennantRange < atr * 2.4;
      if(bullPole > 0.02 && tightPennant && rates[0].close > HighestHighShifted(rates, pennantLen, 1)) mask |= P_BULL_PENNANT;
      if(bearPole > 0.02 && tightPennant && rates[0].close < LowestLowShifted(rates, pennantLen, 1)) mask |= P_BEAR_PENNANT;
   }

   double flatThresh = atr * 0.03;
   if(MathAbs(slopeHigh) <= flatThresh && slopeLow > 0 && converging) mask |= P_ASC_TRIANGLE;
   if(MathAbs(slopeLow) <= flatThresh && slopeHigh < 0 && converging) mask |= P_DESC_TRIANGLE;
   if(slopeHigh < 0 && slopeLow > 0 && converging) mask |= P_SYM_TRIANGLE;

   return mask;
}

bool GetRecentPivots(MqlRates &rates[], const int total, double &h1, double &h2, double &h3, double &l1, double &l2, double &l3)
{
   double highs[3];
   double lows[3];
   int hc = 0, lc = 0;
   int start = InpPivotLookback;
   int end = MathMin(total - InpPivotLookback - 1, 220);

   for(int i = start; i <= end && (hc < 3 || lc < 3); i++)
   {
      bool isHigh = true;
      bool isLow = true;
      for(int k = 1; k <= InpPivotLookback; k++)
      {
         if(rates[i].high <= rates[i-k].high || rates[i].high <= rates[i+k].high) isHigh = false;
         if(rates[i].low >= rates[i-k].low || rates[i].low >= rates[i+k].low) isLow = false;
      }
      if(isHigh && hc < 3) highs[hc++] = rates[i].high;
      if(isLow && lc < 3) lows[lc++] = rates[i].low;
   }

   if(hc < 3 || lc < 3)
      return false;

   h1 = highs[0]; h2 = highs[1]; h3 = highs[2];
   l1 = lows[0];  l2 = lows[1];  l3 = lows[2];
   return true;
}

bool GetStructureSlopes(MqlRates &rates[], const int total, const int len, double &slopeHigh, double &slopeLow)
{
   if(total < len + 5)
      return false;

   slopeHigh = LinearSlope(rates, len, true);
   slopeLow = LinearSlope(rates, len, false);

   double widthNow = HighestHigh(rates, len) - LowestLow(rates, len);
   int shift = MathMax(2, len / 2);
   double widthPast = HighestHighShifted(rates, len, shift) - LowestLowShifted(rates, len, shift);

   return (widthPast > 0 && widthNow < widthPast);
}

double LinearSlope(MqlRates &rates[], const int len, const bool useHigh)
{
   double sx = 0, sy = 0, sxy = 0, sxx = 0;
   for(int x = 0; x < len; x++)
   {
      int idx = len - 1 - x;
      double y = useHigh ? rates[idx].high : rates[idx].low;
      sx += x;
      sy += y;
      sxy += x * y;
      sxx += x * x;
   }
   double denom = len * sxx - sx * sx;
   if(MathAbs(denom) < 1e-8)
      return 0.0;
   return (len * sxy - sx * sy) / denom;
}

double CalcEMA(MqlRates &rates[], const int total, const int period)
{
   int len = MathMin(total, period + 200);
   int oldest = len - 1;
   double alpha = 2.0 / (period + 1.0);
   double ema = rates[oldest].close;
   for(int i = oldest - 1; i >= 0; i--)
      ema = alpha * rates[i].close + (1.0 - alpha) * ema;
   return ema;
}

double CalcATR(MqlRates &rates[], const int total, const int period)
{
   if(total < period + 2)
      return (rates[0].high - rates[0].low);

   double sum = 0.0;
   for(int i = 1; i <= period; i++)
   {
      double tr1 = rates[i-1].high - rates[i-1].low;
      double tr2 = MathAbs(rates[i-1].high - rates[i].close);
      double tr3 = MathAbs(rates[i-1].low - rates[i].close);
      sum += MathMax(tr1, MathMax(tr2, tr3));
   }
   return sum / period;
}

double HighestHigh(MqlRates &rates[], const int len)
{
   double v = -DBL_MAX;
   for(int i = 0; i < len; i++)
      if(rates[i].high > v) v = rates[i].high;
   return v;
}

double LowestLow(MqlRates &rates[], const int len)
{
   double v = DBL_MAX;
   for(int i = 0; i < len; i++)
      if(rates[i].low < v) v = rates[i].low;
   return v;
}

double HighestHighShifted(MqlRates &rates[], const int len, const int shift)
{
   double v = -DBL_MAX;
   for(int i = shift; i < shift + len; i++)
      if(rates[i].high > v) v = rates[i].high;
   return v;
}

double LowestLowShifted(MqlRates &rates[], const int len, const int shift)
{
   double v = DBL_MAX;
   for(int i = shift; i < shift + len; i++)
      if(rates[i].low < v) v = rates[i].low;
   return v;
}

string MaskToText(const int mask)
{
   string out = "";
   if((mask & P_DOUBLE_TOP) != 0) out += "Doble techo | ";
   if((mask & P_DOUBLE_BOTTOM) != 0) out += "Doble suelo | ";
   if((mask & P_HEAD_SHOULDERS) != 0) out += "HCH | ";
   if((mask & P_RISING_WEDGE) != 0) out += "Cuña alcista | ";
   if((mask & P_FALLING_WEDGE) != 0) out += "Cuña bajista | ";
   if((mask & P_CONT_FALLING_WEDGE_BULL) != 0) out += "Continuación alcista (cuña bajista) | ";
   if((mask & P_CONT_RISING_WEDGE_BEAR) != 0) out += "Continuación bajista (cuña alcista) | ";
   if((mask & P_BULL_RECT) != 0) out += "Rectángulo alcista | ";
   if((mask & P_BEAR_RECT) != 0) out += "Rectángulo bajista | ";
   if((mask & P_BULL_PENNANT) != 0) out += "Banderín alcista | ";
   if((mask & P_BEAR_PENNANT) != 0) out += "Banderín bajista | ";
   if((mask & P_ASC_TRIANGLE) != 0) out += "Triángulo ascendente | ";
   if((mask & P_DESC_TRIANGLE) != 0) out += "Triángulo descendente | ";
   if((mask & P_SYM_TRIANGLE) != 0) out += "Triángulo simétrico | ";

   if(out == "")
      return "Sin patrón";

   return StringSubstr(out, 0, StringLen(out) - 3);
}

int OnCalculate(const int rates_total,
                const int prev_calculated,
                const int begin,
                const double &price[])
{
   return rates_total;
}
