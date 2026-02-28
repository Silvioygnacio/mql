#property strict
#property description "Panel Screener multi-activo para MQL5"
#property version   "1.00"

input string InpTemplateName = "MyTemplate.tpl";
input int    InpRefreshSeconds = 15;
input int    InpFontSize = 8;

string ASSETS[] = {
   "EURUSD","USDJPY","GBPUSD","AUDUSD","USDCHF","USDCAD","NZDUSD","EURGBP","EURAUD","GBPJPY",
   "AUDJPY","EURCAD","NZDJPY","GBPAUD","CHFJPY","CADJPY","GER40.cash","US500.cash","US100.cash",
   "US30.cash","USOIL.cash","XAUUSD"
};

ENUM_TIMEFRAMES TF_TREND[] = {PERIOD_M5,PERIOD_H1,PERIOD_H4,PERIOD_D1};
ENUM_TIMEFRAMES TF_FIBO[]  = {PERIOD_H1,PERIOD_H4,PERIOD_D1};
ENUM_TIMEFRAMES TF_RSI[]   = {PERIOD_M1,PERIOD_M5,PERIOD_H1,PERIOD_H4,PERIOD_D1};
ENUM_TIMEFRAMES TF_CANDLE[]= {PERIOD_M1,PERIOD_M5,PERIOD_H1,PERIOD_H4,PERIOD_D1};
string TF_TREND_TXT[] = {"5M","1H","4H","1D"};
string TF_FIBO_TXT[]  = {"1H","4H","1D"};
string TF_RSI_TXT[]   = {"1M","5M","1H","4H","1D"};
string TF_CANDLE_TXT[]= {"1M","5M","1H","4H","1D"};

int COL_X[] = {10,140,200,260,320,380,450,520,590,670,740,810,880,950,1030,1120,1210,1300,1390,1480};
int ROW_START = 60;
int ROW_H = 18;

struct SymbolSignal
{
   string symbol;
   int strength;
   string trend[4];
   string fibo[3];
   string rsi[5];
   string candle[5];
};

SymbolSignal g_data[];

string Id(const string key) { return "SCR_" + key; }

void CreateLabel(const string id,const int x,const int y,const string txt,const color clr=clrWhite,const int size=8)
{
   if(ObjectFind(0,id)<0) ObjectCreate(0,id,OBJ_LABEL,0,0,0);
   ObjectSetInteger(0,id,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,id,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,id,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,id,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,id,OBJPROP_FONTSIZE,size);
   ObjectSetString(0,id,OBJPROP_FONT,"Consolas");
   ObjectSetString(0,id,OBJPROP_TEXT,txt);
}

void CreateButton(const string id,const int x,const int y,const string txt)
{
   if(ObjectFind(0,id)<0) ObjectCreate(0,id,OBJ_BUTTON,0,0,0);
   ObjectSetInteger(0,id,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,id,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,id,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,id,OBJPROP_XSIZE,70);
   ObjectSetInteger(0,id,OBJPROP_YSIZE,16);
   ObjectSetInteger(0,id,OBJPROP_FONTSIZE,7);
   ObjectSetInteger(0,id,OBJPROP_COLOR,clrBlack);
   ObjectSetInteger(0,id,OBJPROP_BGCOLOR,clrLightGray);
   ObjectSetString(0,id,OBJPROP_TEXT,txt);
}

int StrengthFor(string symbol)
{
   int hAdx=iADX(symbol,PERIOD_H1,14);
   int hRsi=iRSI(symbol,PERIOD_H1,14,PRICE_CLOSE);
   if(hAdx==INVALID_HANDLE || hRsi==INVALID_HANDLE) return 0;

   double adx[1],rsi[1];
   if(CopyBuffer(hAdx,0,0,1,adx)<1 || CopyBuffer(hRsi,0,0,1,rsi)<1) return 0;
   IndicatorRelease(hAdx);
   IndicatorRelease(hRsi);

   int s=(int)MathRound(MathMin(100.0,MathMax(0.0,adx[0]*2.0 + MathAbs(rsi[0]-50.0))));
   return s;
}

string TrendFor(string symbol, ENUM_TIMEFRAMES tf)
{
   int fast=iMA(symbol,tf,20,0,MODE_EMA,PRICE_CLOSE);
   int slow=iMA(symbol,tf,50,0,MODE_EMA,PRICE_CLOSE);
   if(fast==INVALID_HANDLE || slow==INVALID_HANDLE) return "N/A";
   double a[1],b[1];
   if(CopyBuffer(fast,0,0,1,a)<1 || CopyBuffer(slow,0,0,1,b)<1) return "N/A";
   IndicatorRelease(fast); IndicatorRelease(slow);
   if(a[0]>b[0]) return "Alcista";
   if(a[0]<b[0]) return "Bajista";
   return "Lateral";
}

string FiboActiveLevel(string symbol, ENUM_TIMEFRAMES tf)
{
   MqlRates rates[];
   if(CopyRates(symbol,tf,0,120,rates)<120) return "N/A";
   double hi=-DBL_MAX,lo=DBL_MAX;
   for(int i=0;i<ArraySize(rates);i++) { hi=MathMax(hi,rates[i].high); lo=MathMin(lo,rates[i].low); }
   double price=SymbolInfoDouble(symbol,SYMBOL_BID);
   if(price<=0) price=rates[0].close;
   double lvls[6]={0.236,0.382,0.5,0.618,0.786,1.0};
   string txt[6]={"23.6%","38.2%","50%","61.8%","78.6%","100%"};

   double best=DBL_MAX; int idx=0;
   for(int i=0;i<6;i++)
   {
      double p=hi-(hi-lo)*lvls[i];
      double d=MathAbs(price-p);
      if(d<best){ best=d; idx=i; }
   }
   return txt[idx];
}

string RsiState(string symbol,ENUM_TIMEFRAMES tf)
{
   int h=iRSI(symbol,tf,14,PRICE_CLOSE);
   if(h==INVALID_HANDLE) return "N/A";
   double v[1];
   if(CopyBuffer(h,0,0,1,v)<1){ IndicatorRelease(h); return "N/A"; }
   IndicatorRelease(h);
   if(v[0]>=70) return "Sobrecompra";
   if(v[0]<=30) return "Sobreventa";
   return "Neutro";
}

string CandlePattern(string symbol, ENUM_TIMEFRAMES tf)
{
   MqlRates r[3];
   if(CopyRates(symbol,tf,0,3,r)<3) return "N/A";
   bool bullEngulf=(r[1].close<r[1].open && r[0].close>r[0].open && r[0].open<r[1].close && r[0].close>r[1].open);
   bool bearEngulf=(r[1].close>r[1].open && r[0].close<r[0].open && r[0].open>r[1].close && r[0].close<r[1].open);

   double body=MathAbs(r[0].close-r[0].open);
   double upper=r[0].high-MathMax(r[0].close,r[0].open);
   double lower=MathMin(r[0].close,r[0].open)-r[0].low;
   bool reject=(upper>body*1.8 || lower>body*1.8);

   if(bullEngulf || bearEngulf) return "Envolvente";
   if(reject) return "Rechazo";
   return "-";
}

void ScanAll()
{
   ArrayResize(g_data,ArraySize(ASSETS));
   for(int i=0;i<ArraySize(ASSETS);i++)
   {
      string s=ASSETS[i];
      SymbolSelect(s,true);
      g_data[i].symbol=s;
      g_data[i].strength=StrengthFor(s);
      for(int j=0;j<4;j++) g_data[i].trend[j]=TrendFor(s,TF_TREND[j]);
      for(int j=0;j<3;j++) g_data[i].fibo[j]=FiboActiveLevel(s,TF_FIBO[j]);
      for(int j=0;j<5;j++) g_data[i].rsi[j]=RsiState(s,TF_RSI[j]);
      for(int j=0;j<5;j++) g_data[i].candle[j]=CandlePattern(s,TF_CANDLE[j]);
   }
}

color TrendColor(string v)
{
   if(v=="Alcista") return clrLime;
   if(v=="Bajista") return clrTomato;
   return clrKhaki;
}

void DrawHeaders()
{
   CreateLabel(Id("H0"),COL_X[0],20,"Activo",clrAqua,InpFontSize+1);
   CreateLabel(Id("H1"),COL_X[1],20,"Fuerza",clrAqua,InpFontSize+1);
   CreateLabel(Id("H2"),COL_X[2],20,"Tendencial 5M 1H 4H 1D",clrAqua,InpFontSize+1);
   CreateLabel(Id("H3"),COL_X[6],20,"Fibonacci 1H 4H 1D",clrAqua,InpFontSize+1);
   CreateLabel(Id("H4"),COL_X[9],20,"RSI extremo 1M 5M 1H 4H 1D",clrAqua,InpFontSize+1);
   CreateLabel(Id("H5"),COL_X[14],20,"Velas 1M 5M 1H 4H 1D",clrAqua,InpFontSize+1);
   CreateLabel(Id("H6"),COL_X[19],20,"Abrir",clrAqua,InpFontSize+1);
}

void DrawRow(int i, SymbolSignal &d)
{
   int y=ROW_START+i*ROW_H;
   CreateLabel(Id("A_"+(string)i),COL_X[0],y,d.symbol,clrWhite,InpFontSize);
   CreateLabel(Id("S_"+(string)i),COL_X[1],y,(string)d.strength,(d.strength>=60?clrLime:(d.strength<=40?clrTomato:clrKhaki)),InpFontSize);

   for(int j=0;j<4;j++) CreateLabel(Id("T_"+(string)i+"_"+(string)j),COL_X[2+j],y,d.trend[j],TrendColor(d.trend[j]),InpFontSize);
   for(int j=0;j<3;j++) CreateLabel(Id("F_"+(string)i+"_"+(string)j),COL_X[6+j],y,d.fibo[j],clrLightSteelBlue,InpFontSize);
   for(int j=0;j<5;j++) CreateLabel(Id("R_"+(string)i+"_"+(string)j),COL_X[9+j],y,d.rsi[j],clrWhite,InpFontSize);
   for(int j=0;j<5;j++) CreateLabel(Id("C_"+(string)i+"_"+(string)j),COL_X[14+j],y,d.candle[j],clrSilver,InpFontSize);

   CreateButton(Id("OPEN_"+(string)i),COL_X[19],y-2,"Grafico");
}

void DrawPanel()
{
   DrawHeaders();
   for(int i=0;i<ArraySize(g_data);i++) DrawRow(i,g_data[i]);
   ChartRedraw(0);
}

void DrawDetectedPattern(long chart_id, SymbolSignal &d)
{
   string base="PAT_"+d.symbol+"_";
   ObjectDelete(chart_id,base+"trend");
   ObjectDelete(chart_id,base+"txt");
   ObjectDelete(chart_id,base+"fibo");

   MqlRates rates[];
   if(CopyRates(d.symbol,PERIOD_H1,0,200,rates)<200) return;
   datetime t1=rates[150].time;
   datetime t2=rates[0].time;
   double p1=rates[150].close;
   double p2=rates[0].close;

   ObjectCreate(chart_id,base+"trend",OBJ_TREND,0,t1,p1,t2,p2);
   ObjectSetInteger(chart_id,base+"trend",OBJPROP_COLOR,clrDeepSkyBlue);
   ObjectSetInteger(chart_id,base+"trend",OBJPROP_WIDTH,2);

   int idxHi=iHighest(d.symbol,PERIOD_H1,MODE_HIGH,150,0);
   int idxLo=iLowest(d.symbol,PERIOD_H1,MODE_LOW,150,0);
   double hi=iHigh(d.symbol,PERIOD_H1,idxHi);
   double lo=iLow(d.symbol,PERIOD_H1,idxLo);
   datetime tHi=iTime(d.symbol,PERIOD_H1,idxHi);
   datetime tLo=iTime(d.symbol,PERIOD_H1,idxLo);

   ObjectCreate(chart_id,base+"fibo",OBJ_FIBO,0,tHi,hi,tLo,lo);
   ObjectSetInteger(chart_id,base+"fibo",OBJPROP_COLOR,clrOrange);

   string txt="Plantilla: "+InpTemplateName+" | Tendencia 1H: "+d.trend[1]+" | Fibo 1H: "+d.fibo[0]+" | Vela 1H: "+d.candle[2];
   ObjectCreate(chart_id,base+"txt",OBJ_TEXT,0,iTime(d.symbol,PERIOD_H1,5),iHigh(d.symbol,PERIOD_H1,5));
   ObjectSetString(chart_id,base+"txt",OBJPROP_TEXT,txt);
   ObjectSetInteger(chart_id,base+"txt",OBJPROP_COLOR,clrWhite);
}

void OpenChartAndApplyTemplate(SymbolSignal &d)
{
   long chart_id=ChartOpen(d.symbol,PERIOD_H1);
   if(chart_id<=0) return;

   if(StringLen(InpTemplateName)>0) ChartApplyTemplate(chart_id,InpTemplateName);
   DrawDetectedPattern(chart_id,d);
}

int OnInit()
{
   EventSetTimer(MathMax(5,InpRefreshSeconds));
   ScanAll();
   DrawPanel();
   return(INIT_SUCCEEDED);
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   for(int i=ObjectsTotal(0)-1;i>=0;i--)
   {
      string name=ObjectName(0,i);
      if(StringFind(name,"SCR_")==0) ObjectDelete(0,name);
   }
}

void OnTimer()
{
   ScanAll();
   DrawPanel();
}

void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
{
   if(id!=CHARTEVENT_OBJECT_CLICK) return;
   if(StringFind(sparam,Id("OPEN_"))!=0) return;

   string idx_txt=StringSubstr(sparam,StringLen(Id("OPEN_")));
   int idx=(int)StringToInteger(idx_txt);
   if(idx>=0 && idx<ArraySize(g_data)) OpenChartAndApplyTemplate(g_data[idx]);
}
