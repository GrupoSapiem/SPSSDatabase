unit SPSSDatabase;

interface

uses
  System.SysUtils, System.Classes, System.Math, System.DateUtils,
  System.Generics.Collections;

type
  EInvalidSPSSData = class(Exception);

  TSPSSMeasure = (smNominal, smOrdinal, smScale);
  TSPSSAlignment = (saLeft, saCenter, saRight);

  TSPSSFormatType = (
    ftAuto,
    ftNumeric,
    ftComma,
    ftDot,
    ftDollar,
    ftPercent,
    ftScientific,
    ftString,
    ftDate,
    ftADate,
    ftEDate,
    ftJDate,
    ftSDate,
    ftTime,
    ftDTime,
    ftDateTime,
    ftQyr,
    ftMoyr,
    ftWkyr,
    ftMTime,
    ftYmdHms,
    ftWkDay,
    ftMonth
  );

  TSPSSMissingKind = (mkNone, mkValues, mkRange, mkRangeWithValue);

  TSPSSValue = record
    IsMissing: Boolean;
    IsText: Boolean;
    Number: Double;
    Text: string;
    class function Num(const AValue: Double): TSPSSValue; static;
    class function Str(const AText: string): TSPSSValue; static;
    class function Miss: TSPSSValue; static;
    class operator Implicit(const AValue: Double): TSPSSValue;
    class operator Implicit(const AValue: Integer): TSPSSValue;
    class operator Implicit(const AValue: string): TSPSSValue;
  end;

  TSPSSValueArray = array of TSPSSValue;

  TSPSSValueLabel = record
    Value: TSPSSValue;
    LabelText: string;
  end;

  TSPSSVariable = class
  private
    FName: string;
    FLabelText: string;
    FFormat: TSPSSFormatType;
    FWidth: Integer;
    FDecimals: Integer;
    FIsString: Boolean;
    FMeasure: TSPSSMeasure;
    FAlignment: TSPSSAlignment;
    FDisplayWidth: Integer;
    FValueLabels: TArray<TSPSSValueLabel>;
    FMissingKind: TSPSSMissingKind;
    FMissingValues: TArray<Double>;
    FMissingTexts: TArray<string>;
    FMissingFrom: Double;
    FMissingTo: Double;
    FMissingRangeValue: Double;
    function GetValueLabel(Index: Integer): TSPSSValueLabel;
    function GetValueLabelCount: Integer;
    function GetMissingValueCount: Integer;
    function GetMissingValue(Index: Integer): Double;
    function GetMissingTextCount: Integer;
    function GetMissingText(Index: Integer): string;
  public
    constructor Create(const AName: string; AFormat: TSPSSFormatType;
      AWidth, ADecimals: Integer; const ALabelText: string);
    procedure AddValueLabel(const AValue: Double; const ALabelText: string); overload;
    procedure AddValueLabel(const AValue: string; const ALabelText: string); overload;
    procedure ClearValueLabels;
    procedure SetMissingValues(const AValues: array of Double); overload;
    procedure SetMissingValues(const AValues: array of string); overload;
    procedure SetMissingRange(const AFrom, ATo: Double);
    procedure SetMissingRangeWithValue(const AFrom, ATo, AExtra: Double);
    procedure ClearMissing;
    property Name: string read FName;
    property LabelText: string read FLabelText write FLabelText;
    property Format: TSPSSFormatType read FFormat;
    property Width: Integer read FWidth;
    property Decimals: Integer read FDecimals;
    property IsString: Boolean read FIsString;
    property Measure: TSPSSMeasure read FMeasure write FMeasure;
    property Alignment: TSPSSAlignment read FAlignment write FAlignment;
    property DisplayWidth: Integer read FDisplayWidth write FDisplayWidth;
    property ValueLabelCount: Integer read GetValueLabelCount;
    property ValueLabels[Index: Integer]: TSPSSValueLabel read GetValueLabel;
    property MissingKind: TSPSSMissingKind read FMissingKind;
    property MissingValueCount: Integer read GetMissingValueCount;
    property MissingValues[Index: Integer]: Double read GetMissingValue;
    property MissingTextCount: Integer read GetMissingTextCount;
    property MissingTexts[Index: Integer]: string read GetMissingText;
  end;

  TSPSSDatabase = class
  private
    FVariables: TObjectList<TSPSSVariable>;
    FCases: TList<TSPSSValueArray>;
    FNotes: TStringList;
    FFileLabel: string;
    function GetVariable(Index: Integer): TSPSSVariable;
    function GetVariableCount: Integer;
    function GetCaseCount: Integer;
    function GetCase(Index: Integer): TSPSSValueArray;
    procedure SetFileLabel(const Value: string);
  public
    constructor Create;
    destructor Destroy; override;
    function AddVariable(const AName: string; AFormat: TSPSSFormatType = ftAuto;
      AWidth: Integer = 0; ADecimals: Integer = -1;
      const ALabelText: string = ''): TSPSSVariable;
    function AddNumeric(const AName: string; AFormat: TSPSSFormatType = ftNumeric;
      AWidth: Integer = 0; ADecimals: Integer = -1;
      const ALabelText: string = ''): TSPSSVariable;
    function AddString(const AName: string; AWidth: Integer;
      const ALabelText: string = ''): TSPSSVariable;
    function AddCase(const AValues: array of TSPSSValue): Integer;
    procedure ClearCases;
    procedure Clear;
    procedure SaveToSav(const AFileName: string);
    procedure SaveToRaw(const ADataFileName, ASyntaxFileName: string);
    property Variables[Index: Integer]: TSPSSVariable read GetVariable; default;
    property VariableCount: Integer read GetVariableCount;
    property Cases[Index: Integer]: TSPSSValueArray read GetCase;
    property CaseCount: Integer read GetCaseCount;
    property FileLabel: string read FFileLabel write SetFileLabel;
    property Notes: TStringList read FNotes;
  end;

function SPSSNum(const AValue: Double): TSPSSValue;
function SPSSStr(const AText: string): TSPSSValue;
function SPSSMiss: TSPSSValue;

implementation

const
  SPSS_EPOCH_DELTA_DAYS = 115859;
  SAV_SYSMIS_BITS: UInt64 = $FFEFFFFFFFFFFFFF;
  SAV_HIGHEST_BITS: UInt64 = $7FEFFFFFFFFFFFFF;
  SAV_LOWEST_BITS: UInt64 = $FFEFFFFFFFFFFFFE;
  SAV_CONTINUATION_FORMAT = $011D01;
  SPSS_MAX_STRING_WIDTH = 32767;
  SPSS_MAX_VALUE_LABEL_BYTES = 120;
  SPSS_MAX_VAR_LABEL_BYTES = 255;
  SPSS_DOC_LINE_BYTES = 80;

  MonthNames: array[1..12] of string = (
    'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
    'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'
  );
  WeekDayNames: array[1..7] of string = (
    'SUNDAY', 'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY'
  );
  MonthFullNames: array[1..12] of string = (
    'JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE',
    'JULY', 'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER'
  );

type
  TSavVarLayout = record
    Offset: Integer;
    StorageWidth: Integer;
    Segments: Integer;
    DictIndex: Integer;
    ShortName: string;
    GhostNames: TArray<string>;
  end;

function IsFiniteNumber(const V: Double): Boolean;
begin
  Result := (V = V) and (Abs(V) <= MaxDouble);
end;

function MakeInvariantFS: TFormatSettings;
begin
  Result := TFormatSettings.Create;
  Result.DecimalSeparator := '.';
  Result.ThousandSeparator := ',';
end;

function Utf8Bytes(const S: string): TBytes;
begin
  Result := TEncoding.UTF8.GetBytes(S);
end;

function Utf8ByteLength(const S: string): Integer;
begin
  Result := TEncoding.UTF8.GetByteCount(S);
end;

function Utf8LimitedBytes(const S: string; MaxBytes: Integer): TBytes;
var
  Full: TBytes;
  I, Step: Integer;
  Lead: Byte;
begin
  Full := TEncoding.UTF8.GetBytes(S);
  if Length(Full) <= MaxBytes then
    Exit(Full);
  I := 0;
  while I < Length(Full) do
  begin
    Lead := Full[I];
    if Lead < $80 then
      Step := 1
    else if (Lead and $E0) = $C0 then
      Step := 2
    else if (Lead and $F0) = $E0 then
      Step := 3
    else if (Lead and $F8) = $F0 then
      Step := 4
    else
      Step := 1;
    if I + Step > MaxBytes then
      Break;
    Inc(I, Step);
  end;
  Result := Copy(Full, 0, I);
end;

function HasLineBreak(const S: string): Boolean;
begin
  Result := (Pos(#13, S) > 0) or (Pos(#10, S) > 0);
end;

function QuoteSPSS(const S: string): string;
begin
  Result := '''' + StringReplace(S, '''', '''''', [rfReplaceAll]) + '''';
end;

function NormalizeZero(const V: Double): Double;
begin
  if V = 0 then
    Result := 0
  else
    Result := V;
end;

function GeneralNumberText(const V: Double): string;
var
  FS: TFormatSettings;
begin
  FS := MakeInvariantFS;
  Result := FloatToStrF(NormalizeZero(V), ffGeneral, 15, 0, FS);
end;

function ScientificText(const V: Double; Decimals: Integer): string;
var
  FS: TFormatSettings;
  Pattern: string;
begin
  FS := MakeInvariantFS;
  if Decimals < 0 then
    Decimals := 0;
  Pattern := '0';
  if Decimals > 0 then
    Pattern := Pattern + '.' + StringOfChar('0', Decimals);
  Pattern := Pattern + 'E+000';
  Result := FormatFloat(Pattern, NormalizeZero(V), FS);
end;

function ExpandExponentText(const S: string): string;
var
  P, DotPos, IntDigits, NewPos, ExpVal: Integer;
  Mant, Digits: string;
  Neg: Boolean;
begin
  P := Pos('E', UpperCase(S));
  if P = 0 then
    Exit(S);
  Mant := Copy(S, 1, P - 1);
  ExpVal := StrToInt(Copy(S, P + 1, Length(S) - P));
  Neg := (Mant <> '') and (Mant[1] = '-');
  if Neg then
    Delete(Mant, 1, 1)
  else if (Mant <> '') and (Mant[1] = '+') then
    Delete(Mant, 1, 1);
  DotPos := Pos('.', Mant);
  if DotPos > 0 then
    IntDigits := DotPos - 1
  else
    IntDigits := Length(Mant);
  Digits := StringReplace(Mant, '.', '', []);
  NewPos := IntDigits + ExpVal;
  if NewPos <= 0 then
  begin
    Result := '0.' + StringOfChar('0', -NewPos) + Digits;
  end
  else if NewPos >= Length(Digits) then
  begin
    Result := Digits + StringOfChar('0', NewPos - Length(Digits));
  end
  else
  begin
    Result := Copy(Digits, 1, NewPos) + '.' + Copy(Digits, NewPos + 1, Length(Digits) - NewPos);
  end;
  while (Length(Result) > 1) and (Result[Length(Result)] = '0') and
        (Pos('.', Result) > 0) do
    Delete(Result, Length(Result), 1);
  if (Length(Result) > 0) and (Result[Length(Result)] = '.') then
    Delete(Result, Length(Result), 1);
  if Neg then
    Result := '-' + Result;
end;

function RawDecimalText(const V: TSPSSVariable; const Value: Double): string;
var
  Base: string;
  FracLen, P: Integer;
begin
  Base := GeneralNumberText(Value);
  if (Pos('E', UpperCase(Base)) > 0) then
    Base := ExpandExponentText(Base);
  P := Pos('.', Base);
  if V.Decimals > 0 then
  begin
    if P = 0 then
      Base := Base + '.' + StringOfChar('0', V.Decimals)
    else
    begin
      FracLen := Length(Base) - P;
      if FracLen < V.Decimals then
        Base := Base + StringOfChar('0', V.Decimals - FracLen);
    end;
  end;
  if V.Format = ftDot then
  begin
    P := Pos('.', Base);
    if P > 0 then
      Base[P] := ',';
  end;
  Result := Base;
end;

function FormatYear(Year, Digits: Integer): string;
begin
  if Digits < 1 then
    Digits := 4;
  Result := IntToStr(Year);
  while Length(Result) < Digits do
    Result := '0' + Result;
  if Length(Result) > Digits then
    Result := Copy(Result, Length(Result) - Digits + 1, Digits);
end;

procedure SerialDateParts(const Value: Double; out SPSSDay: Int64;
  out Year, Month, Day: Word; out SecsOfDay: Integer);
var
  DelphiDate: TDateTime;
begin
  if (not IsFiniteNumber(Value)) or (Value < 0) or (Value > 1.0E15) then
    raise EInvalidSPSSData.Create('SPSS date/time value is out of range');
  SPSSDay := Trunc(Value / 86400.0);
  SecsOfDay := Round(Value - SPSSDay * 86400.0);
  if SecsOfDay >= 86400 then
  begin
    Inc(SPSSDay);
    Dec(SecsOfDay, 86400);
  end;
  try
    DelphiDate := TDateTime(SPSSDay - SPSS_EPOCH_DELTA_DAYS);
    DecodeDate(DelphiDate, Year, Month, Day);
  except
    raise EInvalidSPSSData.Create('SPSS date/time value is out of range');
  end;
end;

function FormatTimeToken(TotalSecs: Int64; Width: Integer): string;
var
  Neg: Boolean;
  AbsSecs, H, M, S: Int64;
begin
  Neg := TotalSecs < 0;
  AbsSecs := Abs(TotalSecs);
  H := AbsSecs div 3600;
  M := (AbsSecs mod 3600) div 60;
  S := AbsSecs mod 60;
  Result := Format('%d:%.2d:%.2d', [H, M, S]);
  if Neg then
    Result := '-' + Result;
  if Length(Result) > Width then
    raise EInvalidSPSSData.CreateFmt('TIME value does not fit format width %d', [Width]);
end;

function FormatMTimeToken(TotalSecs: Int64; Width: Integer): string;
var
  Neg: Boolean;
  AbsSecs, M, S: Int64;
begin
  Neg := TotalSecs < 0;
  AbsSecs := Abs(TotalSecs);
  M := AbsSecs div 60;
  S := AbsSecs mod 60;
  Result := Format('%d:%.2d', [M, S]);
  if Neg then
    Result := '-' + Result;
  if Length(Result) > Width then
    raise EInvalidSPSSData.CreateFmt('MTIME value does not fit format width %d', [Width]);
end;

function FormatDTimeToken(TotalSecs: Int64; Width: Integer): string;
var
  Neg: Boolean;
  AbsSecs, Days, RemSecs, H, M, S: Int64;
begin
  Neg := TotalSecs < 0;
  AbsSecs := Abs(TotalSecs);
  Days := AbsSecs div 86400;
  RemSecs := AbsSecs mod 86400;
  H := RemSecs div 3600;
  M := (RemSecs mod 3600) div 60;
  S := RemSecs mod 60;
  Result := Format('%d %.2d:%.2d:%.2d', [Days, H, M, S]);
  if Neg then
    Result := '-' + Result;
  if Length(Result) > Width then
    raise EInvalidSPSSData.CreateFmt('DTIME value does not fit format width %d', [Width]);
end;

function RenderDateTimeToken(const V: TSPSSVariable; const Value: Double): string;
var
  SPSSDay: Int64;
  Y, M, D: Word;
  Secs, YearDigits, DOY, Week, Q: Integer;
  Hour, Min, Sec: Integer;
  DelphiDate, Jan1: TDateTime;
begin
  SerialDateParts(Value, SPSSDay, Y, M, D, Secs);
  Hour := Secs div 3600;
  Min := (Secs mod 3600) div 60;
  Sec := Secs mod 60;
  DelphiDate := TDateTime(SPSSDay - SPSS_EPOCH_DELTA_DAYS);

  case V.Format of
    ftDate:
      begin
        YearDigits := V.Width - 7;
        if YearDigits < 2 then
          YearDigits := 2;
        Result := Format('%.2d-%s-%s', [D, MonthNames[M], FormatYear(Y, YearDigits)]);
      end;
    ftADate:
      begin
        YearDigits := V.Width - 6;
        if YearDigits < 2 then
          YearDigits := 2;
        Result := Format('%.2d/%.2d/%s', [M, D, FormatYear(Y, YearDigits)]);
      end;
    ftEDate:
      begin
        YearDigits := V.Width - 6;
        if YearDigits < 2 then
          YearDigits := 2;
        Result := Format('%.2d.%.2d.%s', [D, M, FormatYear(Y, YearDigits)]);
      end;
    ftSDate:
      Result := Format('%.4d/%.2d/%.2d', [Y, M, D]);
    ftJDate:
      begin
        Jan1 := EncodeDate(Y, 1, 1);
        DOY := Trunc(DelphiDate) - Trunc(Jan1) + 1;
        Result := Format('%.4d%.3d', [Y, DOY]);
      end;
    ftQyr:
      begin
        Q := (M - 1) div 3 + 1;
        YearDigits := V.Width - 4;
        if YearDigits < 2 then
          YearDigits := 2;
        Result := Format('%d Q %s', [Q, FormatYear(Y, YearDigits)]);
      end;
    ftMoyr:
      begin
        YearDigits := V.Width - 4;
        if YearDigits < 2 then
          YearDigits := 2;
        Result := MonthNames[M] + ' ' + FormatYear(Y, YearDigits);
      end;
    ftWkyr:
      begin
        Jan1 := EncodeDate(Y, 1, 1);
        DOY := Trunc(DelphiDate) - Trunc(Jan1) + 1;
        Week := ((DOY - 1) div 7) + 1;
        YearDigits := V.Width - 6;
        if YearDigits < 2 then
          YearDigits := 2;
        Result := Format('%2d WK %s', [Week, FormatYear(Y, YearDigits)]);
      end;
    ftDateTime:
      begin
        YearDigits := V.Width - 16;
        if YearDigits < 2 then
          YearDigits := 2;
        Result := Format('%.2d-%s-%s %.2d:%.2d:%.2d',
          [D, MonthNames[M], FormatYear(Y, YearDigits), Hour, Min, Sec]);
      end;
    ftYmdHms:
      Result := Format('%.4d-%.2d-%.2d %.2d:%.2d:%.2d',
        [Y, M, D, Hour, Min, Sec]);
  else
    raise EInvalidSPSSData.Create('Unsupported date/time format');
  end;

  if Length(Result) > V.Width then
    raise EInvalidSPSSData.CreateFmt('Date/time value does not fit format width %d', [V.Width]);
end;

function RenderRawNumericToken(const V: TSPSSVariable; const Value: Double): string;
var
  N: Integer;
begin
  case V.Format of
    ftNumeric, ftComma, ftDot, ftDollar, ftPercent:
      Result := RawDecimalText(V, Value);
    ftScientific:
      begin
        Result := GeneralNumberText(Value);
        if Length(Result) > V.Width then
          Result := ScientificText(Value, V.Decimals);
      end;
    ftDate, ftADate, ftEDate, ftJDate, ftSDate, ftQyr, ftMoyr, ftWkyr,
    ftDateTime, ftYmdHms:
      Result := RenderDateTimeToken(V, Value);
    ftTime:
      Result := FormatTimeToken(Round(Value), V.Width);
    ftDTime:
      Result := FormatDTimeToken(Round(Value), V.Width);
    ftMTime:
      Result := FormatMTimeToken(Round(Value), V.Width);
    ftWkDay:
      begin
        N := Round(Value);
        if (Abs(Value - N) > 1.0E-6) or (N < 1) or (N > 7) then
          raise EInvalidSPSSData.Create('WKDAY value must be an integer from 1 to 7');
        Result := WeekDayNames[N];
        if Length(Result) > V.Width then
          raise EInvalidSPSSData.CreateFmt('WKDAY value does not fit format width %d', [V.Width]);
        while Length(Result) < V.Width do
          Result := Result + ' ';
      end;
    ftMonth:
      begin
        N := Round(Value);
        if (Abs(Value - N) > 1.0E-6) or (N < 1) or (N > 12) then
          raise EInvalidSPSSData.Create('MONTH value must be an integer from 1 to 12');
        Result := MonthFullNames[N];
        if Length(Result) > V.Width then
          raise EInvalidSPSSData.CreateFmt('MONTH value does not fit format width %d', [V.Width]);
        while Length(Result) < V.Width do
          Result := Result + ' ';
      end;
  else
    raise EInvalidSPSSData.Create('Unsupported numeric format');
  end;
end;

function RenderRawField(const V: TSPSSVariable; const AValue: TSPSSValue): TBytes;
var
  Bytes: TBytes;
  S: string;
  I: Integer;
begin
  SetLength(Result, V.Width);
  if V.Width > 0 then
    FillChar(Result[0], V.Width, Ord(' '));
  if AValue.IsMissing then
    Exit;
  if V.IsString then
  begin
    Bytes := Utf8LimitedBytes(AValue.Text, V.Width);
    if Length(Bytes) > 0 then
      Move(Bytes[0], Result[0], Length(Bytes));
  end
  else
  begin
    S := RenderRawNumericToken(V, AValue.Number);
    Bytes := TEncoding.ASCII.GetBytes(S);
    if Length(Bytes) > V.Width then
      raise EInvalidSPSSData.CreateFmt('Value "%s" does not fit field %s (width %d)',
        [S, V.Name, V.Width]);
    I := V.Width - Length(Bytes);
    if V.Format in [ftMTime, ftYmdHms] then
      I := 0;
    if Length(Bytes) > 0 then
      Move(Bytes[0], Result[I], Length(Bytes));
  end;
end;

function Base36Text(N: Integer): string;
const
  Digits = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
begin
  Result := '';
  repeat
    Result := Digits[(N mod 36) + 1] + Result;
    N := N div 36;
  until N = 0;
end;

function GenerateUniqueName(const Stem: string; var Counter: Integer;
  Used: TDictionary<string, Byte>): string;
var
  Suffix, Candidate: string;
begin
  repeat
    Suffix := Base36Text(Counter);
    Inc(Counter);
    if Length(Suffix) >= 8 then
      Candidate := Copy(Suffix, Length(Suffix) - 7, 8)
    else
      Candidate := Copy(Stem, 1, 8 - Length(Suffix)) + Suffix;
  until not Used.ContainsKey(Uppercase(Candidate));
  Used.Add(Uppercase(Candidate), 0);
  Result := Uppercase(Candidate);
end;

function SegmentCount(const V: TSPSSVariable): Integer;
begin
  if V.IsString and (V.Width > 255) then
    Result := (V.Width + 251) div 252
  else
    Result := 1;
end;

function StorageWidthOf(const V: TSPSSVariable): Integer;
var
  N, LastWidth: Integer;
begin
  if not V.IsString then
    Exit(8);
  if V.Width > 255 then
  begin
    N := (V.Width + 251) div 252;
    LastWidth := V.Width - (N - 1) * 252;
    Result := (N - 1) * 256 + ((LastWidth + 7) div 8) * 8;
  end
  else
    Result := ((V.Width + 7) div 8) * 8;
end;

function SegmentWidth(const V: TSPSSVariable; SegmentIndex: Integer): Integer;
var
  N: Integer;
begin
  N := SegmentCount(V);
  if SegmentIndex = N - 1 then
    Result := V.Width - (N - 1) * 252
  else
    Result := 255;
end;

procedure GetFormatDefaults(AFormat: TSPSSFormatType; out AWidth, ADecimals: Integer);
begin
  case AFormat of
    ftNumeric: begin AWidth := 8; ADecimals := 2; end;
    ftComma: begin AWidth := 10; ADecimals := 2; end;
    ftDot: begin AWidth := 10; ADecimals := 2; end;
    ftDollar: begin AWidth := 12; ADecimals := 2; end;
    ftPercent: begin AWidth := 8; ADecimals := 2; end;
    ftScientific: begin AWidth := 12; ADecimals := 3; end;
    ftDate: begin AWidth := 11; ADecimals := 0; end;
    ftADate: begin AWidth := 10; ADecimals := 0; end;
    ftEDate: begin AWidth := 10; ADecimals := 0; end;
    ftJDate: begin AWidth := 7; ADecimals := 0; end;
    ftSDate: begin AWidth := 10; ADecimals := 0; end;
    ftTime: begin AWidth := 8; ADecimals := 0; end;
    ftDTime: begin AWidth := 20; ADecimals := 0; end;
    ftDateTime: begin AWidth := 20; ADecimals := 0; end;
    ftQyr: begin AWidth := 8; ADecimals := 0; end;
    ftMoyr: begin AWidth := 8; ADecimals := 0; end;
    ftWkyr: begin AWidth := 10; ADecimals := 0; end;
    ftMTime: begin AWidth := 8; ADecimals := 0; end;
    ftYmdHms: begin AWidth := 20; ADecimals := 0; end;
    ftWkDay: begin AWidth := 9; ADecimals := 0; end;
    ftMonth: begin AWidth := 9; ADecimals := 0; end;
  else
    begin AWidth := 8; ADecimals := 0; end;
  end;
end;

function IsDateFormat(AFormat: TSPSSFormatType): Boolean;
begin
  Result := AFormat in [ftDate, ftADate, ftEDate, ftJDate, ftSDate, ftTime,
    ftDTime, ftDateTime, ftQyr, ftMoyr, ftWkyr, ftMTime, ftYmdHms, ftWkDay, ftMonth];
end;

function FormatTypeCode(AFormat: TSPSSFormatType): Integer;
begin
  case AFormat of
    ftAuto, ftNumeric: Result := 5;
    ftComma: Result := 3;
    ftDot: Result := 32;
    ftDollar: Result := 4;
    ftPercent: Result := 31;
    ftScientific: Result := 17;
    ftString: Result := 1;
    ftDate: Result := 20;
    ftADate: Result := 23;
    ftEDate: Result := 38;
    ftJDate: Result := 24;
    ftSDate: Result := 39;
    ftTime: Result := 21;
    ftDTime: Result := 25;
    ftDateTime: Result := 22;
    ftQyr: Result := 29;
    ftMoyr: Result := 28;
    ftWkyr: Result := 30;
    ftMTime: Result := 21;
    ftYmdHms: Result := 22;
    ftWkDay: Result := 26;
    ftMonth: Result := 27;
  else
    Result := 5;
  end;
end;

function EncodeFormat(AFormat: TSPSSFormatType; AWidth, ADecimals: Integer): Int32;
var
  W, D, T: Int32;
begin
  W := AWidth;
  if W < 0 then W := 0;
  if W > 255 then W := 255;
  D := ADecimals;
  if D < 0 then D := 0;
  if D > 255 then D := 255;
  T := FormatTypeCode(AFormat);
  Result := (T shl 16) or (W shl 8) or D;
end;

function EncodeExtendedFormat(AFormat: TSPSSFormatType; AWidth,
  ADecimals: Integer): Int32;
var
  W, D, T: Int32;
begin
  W := AWidth;
  if W < 0 then W := 0;
  if W > 255 then W := 255;
  D := ADecimals;
  if D < 0 then D := 0;
  if D > 255 then D := 255;
  case AFormat of
    ftMTime: T := 85;
    ftYmdHms: T := 86;
  else
    T := FormatTypeCode(AFormat);
  end;
  Result := (T shl 16) or (W shl 8) or D;
end;

procedure ValidateVariableName(const AName: string);
const
  Reserved: array[0..12] of string = (
    'ALL', 'AND', 'BY', 'EQ', 'GE', 'GT', 'LE', 'LT', 'NE', 'NOT', 'OR', 'TO', 'WITH'
  );
var
  I: Integer;
  C: Char;
  Up: string;
begin
  if AName = '' then
    raise EInvalidSPSSData.Create('Variable name cannot be empty');
  if Length(AName) > 64 then
    raise EInvalidSPSSData.CreateFmt('Variable name "%s" exceeds 64 characters', [AName]);
  C := AName[1];
  if not CharInSet(C, ['A'..'Z', 'a'..'z', '@']) then
    raise EInvalidSPSSData.CreateFmt('Variable name "%s" must start with a letter or @', [AName]);
  for I := 1 to Length(AName) do
  begin
    C := AName[I];
    if not CharInSet(C, ['A'..'Z', 'a'..'z', '0'..'9', '_', '.', '$', '#', '@']) then
      raise EInvalidSPSSData.CreateFmt('Variable name "%s" contains an invalid character', [AName]);
  end;
  if AName[Length(AName)] = '.' then
    raise EInvalidSPSSData.CreateFmt('Variable name "%s" cannot end with a period', [AName]);
  Up := Uppercase(AName);
  for I := 0 to 12 do
    if Up = Reserved[I] then
      raise EInvalidSPSSData.CreateFmt('Variable name "%s" is a reserved word', [AName]);
end;

function MeasureCode(AMeasure: TSPSSMeasure): Int32;
begin
  case AMeasure of
    smNominal: Result := 1;
    smOrdinal: Result := 2;
    smScale: Result := 3;
  else
    Result := 1;
  end;
end;

function AlignmentCode(AAlignment: TSPSSAlignment): Int32;
begin
  case AAlignment of
    saLeft: Result := 0;
    saRight: Result := 1;
    saCenter: Result := 2;
  else
    Result := 0;
  end;
end;

function MeasureSyntaxName(AMeasure: TSPSSMeasure): string;
begin
  case AMeasure of
    smNominal: Result := 'NOMINAL';
    smOrdinal: Result := 'ORDINAL';
    smScale: Result := 'SCALE';
  else
    Result := 'NOMINAL';
  end;
end;

function AlignmentSyntaxName(AAlignment: TSPSSAlignment): string;
begin
  case AAlignment of
    saLeft: Result := 'LEFT';
    saCenter: Result := 'CENTER';
    saRight: Result := 'RIGHT';
  else
    Result := 'LEFT';
  end;
end;

function DefaultAlignment(const V: TSPSSVariable): TSPSSAlignment;
begin
  if V.IsString then
    Result := saLeft
  else
    Result := saRight;
end;

function FormatSpecName(const V: TSPSSVariable): string;
begin
  if V.IsString then
    Exit('A' + IntToStr(V.Width));
  case V.Format of
    ftNumeric:
      if V.Decimals > 0 then Result := Format('F%d.%d', [V.Width, V.Decimals])
      else Result := Format('F%d', [V.Width]);
    ftComma:
      if V.Decimals > 0 then Result := Format('COMMA%d.%d', [V.Width, V.Decimals])
      else Result := Format('COMMA%d', [V.Width]);
    ftDot:
      if V.Decimals > 0 then Result := Format('DOT%d.%d', [V.Width, V.Decimals])
      else Result := Format('DOT%d', [V.Width]);
    ftDollar:
      if V.Decimals > 0 then Result := Format('DOLLAR%d.%d', [V.Width, V.Decimals])
      else Result := Format('DOLLAR%d', [V.Width]);
    ftPercent:
      if V.Decimals > 0 then Result := Format('PCT%d.%d', [V.Width, V.Decimals])
      else Result := Format('PCT%d', [V.Width]);
    ftScientific:
      if V.Decimals > 0 then Result := Format('E%d.%d', [V.Width, V.Decimals])
      else Result := Format('E%d', [V.Width]);
    ftDate: Result := Format('DATE%d', [V.Width]);
    ftADate: Result := Format('ADATE%d', [V.Width]);
    ftEDate: Result := Format('EDATE%d', [V.Width]);
    ftJDate: Result := Format('JDATE%d', [V.Width]);
    ftSDate: Result := Format('SDATE%d', [V.Width]);
    ftTime: Result := Format('TIME%d', [V.Width]);
    ftDTime: Result := Format('DTIME%d', [V.Width]);
    ftDateTime: Result := Format('DATETIME%d', [V.Width]);
    ftQyr: Result := Format('QYR%d', [V.Width]);
    ftMoyr: Result := Format('MOYR%d', [V.Width]);
    ftWkyr: Result := Format('WKYR%d', [V.Width]);
    ftMTime: Result := Format('MTIME%d', [V.Width]);
    ftYmdHms: Result := Format('YMDHMS%d', [V.Width]);
    ftWkDay: Result := Format('WKDAY%d', [V.Width]);
    ftMonth: Result := Format('MONTH%d', [V.Width]);
  else
    Result := 'F8.2';
  end;
end;

class function TSPSSValue.Num(const AValue: Double): TSPSSValue;
begin
  Result.IsMissing := False;
  Result.IsText := False;
  Result.Number := AValue;
  Result.Text := '';
end;

class function TSPSSValue.Str(const AText: string): TSPSSValue;
begin
  Result.IsMissing := False;
  Result.IsText := True;
  Result.Number := 0;
  Result.Text := AText;
end;

class function TSPSSValue.Miss: TSPSSValue;
begin
  Result.IsMissing := True;
  Result.IsText := False;
  Result.Number := 0;
  Result.Text := '';
end;

class operator TSPSSValue.Implicit(const AValue: Double): TSPSSValue;
begin
  Result := TSPSSValue.Num(AValue);
end;

class operator TSPSSValue.Implicit(const AValue: Integer): TSPSSValue;
begin
  Result := TSPSSValue.Num(AValue);
end;

class operator TSPSSValue.Implicit(const AValue: string): TSPSSValue;
begin
  Result := TSPSSValue.Str(AValue);
end;

function SPSSNum(const AValue: Double): TSPSSValue;
begin
  Result := TSPSSValue.Num(AValue);
end;

function SPSSStr(const AText: string): TSPSSValue;
begin
  Result := TSPSSValue.Str(AText);
end;

function SPSSMiss: TSPSSValue;
begin
  Result := TSPSSValue.Miss;
end;

constructor TSPSSVariable.Create(const AName: string; AFormat: TSPSSFormatType;
  AWidth, ADecimals: Integer; const ALabelText: string);
begin
  inherited Create;
  FName := AName;
  FLabelText := ALabelText;
  FFormat := AFormat;
  FWidth := AWidth;
  FDecimals := ADecimals;
  FIsString := AFormat = ftString;
  if FIsString then
  begin
    FMeasure := smNominal;
    FAlignment := saLeft;
  end
  else
  begin
    FMeasure := smScale;
    FAlignment := saRight;
  end;
  FDisplayWidth := 0;
  FMissingKind := mkNone;
  FMissingFrom := 0;
  FMissingTo := 0;
  FMissingRangeValue := 0;
end;

procedure TSPSSVariable.AddValueLabel(const AValue: Double; const ALabelText: string);
var
  N: Integer;
begin
  N := Length(FValueLabels);
  SetLength(FValueLabels, N + 1);
  FValueLabels[N].Value := TSPSSValue.Num(AValue);
  FValueLabels[N].LabelText := ALabelText;
end;

procedure TSPSSVariable.AddValueLabel(const AValue: string; const ALabelText: string);
var
  N: Integer;
begin
  N := Length(FValueLabels);
  SetLength(FValueLabels, N + 1);
  FValueLabels[N].Value := TSPSSValue.Str(AValue);
  FValueLabels[N].LabelText := ALabelText;
end;

procedure TSPSSVariable.ClearValueLabels;
begin
  FValueLabels := nil;
end;

procedure TSPSSVariable.SetMissingValues(const AValues: array of Double);
var
  I: Integer;
begin
  FMissingKind := mkValues;
  FMissingTexts := nil;
  SetLength(FMissingValues, Length(AValues));
  for I := 0 to High(AValues) do
    FMissingValues[I] := AValues[I];
end;

procedure TSPSSVariable.SetMissingValues(const AValues: array of string);
var
  I: Integer;
begin
  FMissingKind := mkValues;
  FMissingValues := nil;
  SetLength(FMissingTexts, Length(AValues));
  for I := 0 to High(AValues) do
    FMissingTexts[I] := AValues[I];
end;

procedure TSPSSVariable.SetMissingRange(const AFrom, ATo: Double);
begin
  FMissingKind := mkRange;
  FMissingValues := nil;
  FMissingTexts := nil;
  FMissingFrom := AFrom;
  FMissingTo := ATo;
  FMissingRangeValue := 0;
end;

procedure TSPSSVariable.SetMissingRangeWithValue(const AFrom, ATo, AExtra: Double);
begin
  FMissingKind := mkRangeWithValue;
  FMissingValues := nil;
  FMissingTexts := nil;
  FMissingFrom := AFrom;
  FMissingTo := ATo;
  FMissingRangeValue := AExtra;
end;

procedure TSPSSVariable.ClearMissing;
begin
  FMissingKind := mkNone;
  FMissingValues := nil;
  FMissingTexts := nil;
  FMissingFrom := 0;
  FMissingTo := 0;
  FMissingRangeValue := 0;
end;

function TSPSSVariable.GetValueLabel(Index: Integer): TSPSSValueLabel;
begin
  Result := FValueLabels[Index];
end;

function TSPSSVariable.GetValueLabelCount: Integer;
begin
  Result := Length(FValueLabels);
end;

function TSPSSVariable.GetMissingValueCount: Integer;
begin
  Result := Length(FMissingValues);
end;

function TSPSSVariable.GetMissingValue(Index: Integer): Double;
begin
  Result := FMissingValues[Index];
end;

function TSPSSVariable.GetMissingTextCount: Integer;
begin
  Result := Length(FMissingTexts);
end;

function TSPSSVariable.GetMissingText(Index: Integer): string;
begin
  Result := FMissingTexts[Index];
end;

procedure RequireSingleLine(const S, AContext: string; AForRaw: Boolean);
begin
  if AForRaw and HasLineBreak(S) then
    raise EInvalidSPSSData.CreateFmt('%s cannot contain line breaks for raw output', [AContext]);
end;

procedure ValidateVariableForSave(const V: TSPSSVariable; AForRaw: Boolean);
var
  I, N, B: Integer;
  VL: TSPSSValueLabel;
begin
  RequireSingleLine(V.FLabelText, 'Variable label for ' + V.Name, AForRaw);
  if V.IsString then
  begin
    if V.FFormat <> ftString then
      raise EInvalidSPSSData.CreateFmt('String variable %s has an invalid format', [V.Name]);
    if (V.Width < 1) or (V.Width > SPSS_MAX_STRING_WIDTH) then
      raise EInvalidSPSSData.CreateFmt('String width for %s must be between 1 and %d', [V.Name, SPSS_MAX_STRING_WIDTH]);
    if V.FMissingKind <> mkNone then
    begin
      if V.FMissingKind <> mkValues then
        raise EInvalidSPSSData.CreateFmt('String variable %s cannot define a missing range', [V.Name]);
      if Length(V.FMissingValues) <> 0 then
        raise EInvalidSPSSData.CreateFmt('String variable %s has numeric missing definitions', [V.Name]);
      N := Length(V.FMissingTexts);
      if (N < 1) or (N > 3) then
        raise EInvalidSPSSData.CreateFmt('String variable %s must define between 1 and 3 missing values', [V.Name]);
      for I := 0 to N - 1 do
      begin
        if V.FMissingTexts[I] = '' then
          raise EInvalidSPSSData.CreateFmt('Missing value for %s cannot be empty', [V.Name]);
        B := Utf8ByteLength(V.FMissingTexts[I]);
        if (B > V.Width) or (B > 8) then
          raise EInvalidSPSSData.CreateFmt('Missing value for string variable %s cannot exceed %d bytes',
            [V.Name, Min(V.Width, 8)]);
        RequireSingleLine(V.FMissingTexts[I], 'Missing value for ' + V.Name, AForRaw);
      end;
    end;
    for I := 0 to High(V.FValueLabels) do
    begin
      VL := V.FValueLabels[I];
      if VL.Value.IsMissing or (not VL.Value.IsText) then
        raise EInvalidSPSSData.CreateFmt('Value label key for string variable %s must be a string', [V.Name]);
      if VL.Value.Text = '' then
        raise EInvalidSPSSData.CreateFmt('Value label key for string variable %s cannot be empty', [V.Name]);
      B := Utf8ByteLength(VL.Value.Text);
      if B > V.Width then
        raise EInvalidSPSSData.CreateFmt('Value label key "%s" exceeds width of variable %s', [VL.Value.Text, V.Name]);
      RequireSingleLine(VL.Value.Text, 'Value label key for ' + V.Name, AForRaw);
    end;
  end
  else
  begin
    if (V.FFormat = ftString) or (V.FFormat = ftAuto) then
      raise EInvalidSPSSData.CreateFmt('Numeric variable %s has an invalid format', [V.Name]);
    if (V.Width < 1) or (V.Width > 255) then
      raise EInvalidSPSSData.CreateFmt('Format width for %s must be between 1 and 255', [V.Name]);
    if (V.Decimals < 0) or (V.Decimals > 255) then
      raise EInvalidSPSSData.CreateFmt('Format decimals for %s must be between 0 and 255', [V.Name]);
    if V.FMissingKind = mkValues then
    begin
      if Length(V.FMissingTexts) <> 0 then
        raise EInvalidSPSSData.CreateFmt('Numeric variable %s has text missing definitions', [V.Name]);
      N := Length(V.FMissingValues);
      if (N < 1) or (N > 3) then
        raise EInvalidSPSSData.CreateFmt('Variable %s must define between 1 and 3 missing values', [V.Name]);
      for I := 0 to N - 1 do
        if not IsFiniteNumber(V.FMissingValues[I]) then
          raise EInvalidSPSSData.CreateFmt('Missing value for %s must be a finite number', [V.Name]);
    end
    else if V.FMissingKind in [mkRange, mkRangeWithValue] then
    begin
      if Length(V.FMissingTexts) <> 0 then
        raise EInvalidSPSSData.CreateFmt('Numeric variable %s has text missing definitions', [V.Name]);
      if (not IsFiniteNumber(V.FMissingFrom)) or (not IsFiniteNumber(V.FMissingTo)) then
        raise EInvalidSPSSData.CreateFmt('Missing range for %s must use finite numbers', [V.Name]);
      if V.FMissingFrom >= V.FMissingTo then
        raise EInvalidSPSSData.CreateFmt('Missing range for %s must have From < To', [V.Name]);
      if V.FMissingKind = mkRangeWithValue then
        if not IsFiniteNumber(V.FMissingRangeValue) then
          raise EInvalidSPSSData.CreateFmt('Missing value for %s must be a finite number', [V.Name]);
    end;
    for I := 0 to High(V.FValueLabels) do
    begin
      VL := V.FValueLabels[I];
      if VL.Value.IsMissing or VL.Value.IsText then
        raise EInvalidSPSSData.CreateFmt('Value label key for numeric variable %s must be a number', [V.Name]);
      if not IsFiniteNumber(VL.Value.Number) then
        raise EInvalidSPSSData.CreateFmt('Value label key for %s must be a finite number', [V.Name]);
    end;
  end;
  for I := 0 to High(V.FValueLabels) do
  begin
    B := Utf8ByteLength(V.FValueLabels[I].LabelText);
    if (B < 1) or (B > SPSS_MAX_VALUE_LABEL_BYTES) then
      raise EInvalidSPSSData.CreateFmt('Value label text for %s must contain between 1 and %d bytes',
        [V.Name, SPSS_MAX_VALUE_LABEL_BYTES]);
    RequireSingleLine(V.FValueLabels[I].LabelText, 'Value label text for ' + V.Name, AForRaw);
  end;
end;

procedure ValidateDatabaseForSave(const ADB: TSPSSDatabase; AForRaw: Boolean);
var
  I, C, N: Integer;
  V: TSPSSVariable;
  CaseVals: TSPSSValueArray;
  Val: TSPSSValue;
begin
  N := ADB.FVariables.Count;
  if N = 0 then
    raise EInvalidSPSSData.Create('At least one variable is required');
  if AForRaw then
    RequireSingleLine(ADB.FFileLabel, 'File label', True);
  for I := 0 to N - 1 do
    ValidateVariableForSave(ADB.FVariables[I], AForRaw);
  if not AForRaw then
    for I := 0 to ADB.FNotes.Count - 1 do
      if Utf8ByteLength(ADB.FNotes[I]) > SPSS_DOC_LINE_BYTES then
        raise EInvalidSPSSData.CreateFmt('Note line %d exceeds %d bytes', [I + 1, SPSS_DOC_LINE_BYTES]);
  for C := 0 to ADB.FCases.Count - 1 do
  begin
    CaseVals := ADB.FCases[C];
    if Length(CaseVals) <> N then
      raise EInvalidSPSSData.CreateFmt('Case %d has %d values; expected %d', [C + 1, Length(CaseVals), N]);
    for I := 0 to N - 1 do
    begin
      V := ADB.FVariables[I];
      Val := CaseVals[I];
      if V.IsString then
      begin
        if not Val.IsMissing then
        begin
          if not Val.IsText then
            raise EInvalidSPSSData.CreateFmt('Case %d: numeric value supplied for string variable %s', [C + 1, V.Name]);
          RequireSingleLine(Val.Text, 'String value for ' + V.Name, AForRaw);
        end;
      end
      else
      begin
        if not Val.IsMissing then
        begin
          if Val.IsText then
            raise EInvalidSPSSData.CreateFmt('Case %d: text value supplied for numeric variable %s', [C + 1, V.Name]);
          if not IsFiniteNumber(Val.Number) then
            raise EInvalidSPSSData.CreateFmt('Case %d: non-finite value for numeric variable %s', [C + 1, V.Name]);
        end;
      end;
    end;
  end;
end;

type
  TSavBuilder = class
  private
    FDB: TSPSSDatabase;
    FStream: TFileStream;
    FLayout: TArray<TSavVarLayout>;
    FRowLen: Integer;
    procedure WriteI32(Value: Int32);
    procedure WriteI64(Value: Int64);
    procedure WriteU64(Value: UInt64);
    procedure WriteDouble(Value: Double);
    procedure WriteSpaces(Count: Integer);
    procedure WritePaddedBytes(const Data: TBytes; TotalLen: Integer);
    procedure WritePaddedAscii(const S: string; TotalLen: Integer);
    procedure WriteName8(const S: string);
    procedure WriteInfoHeader(Subtype, Size, Count: Int32);
    procedure WriteVariableRecord(TypeCode: Int32; HasLabel: Boolean;
      NMissing: Int32; PrintFormat: Int32; const ShortName: string);
    procedure WriteContinuationRecords(Count: Integer);
    procedure WriteVariableLabel(const S: string);
    procedure WriteShortStringFixed8(const S: string);
    procedure BuildLayout;
    procedure WriteHeader;
    procedure WriteVariableRecords;
    procedure WriteValueLabelRecords;
    procedure WriteDocumentRecord;
    procedure WriteIntegerInfoRecord;
    procedure WriteFloatingPointInfoRecord;
    procedure WriteEncodingRecord;
    procedure WriteDisplayRecord;
    procedure WriteLongVarNameRecord;
    procedure WriteVeryLongStringRecord;
    procedure WriteLongStringValueLabelsRecord;
    procedure WriteLongStringMissingValuesRecord;
    procedure WriteExtendedFormatsRecord;
    procedure WriteNumberOfCasesRecord;
    procedure WriteTerminationRecord;
    procedure WriteData;
  public
    constructor Create(ADB: TSPSSDatabase; AStream: TFileStream);
    procedure Build;
  end;

procedure StreamWriteI32(S: TMemoryStream; Value: Int32);
begin
  S.WriteBuffer(Value, SizeOf(Value));
end;

procedure StreamWriteBytes(S: TMemoryStream; const Data: TBytes);
begin
  if Length(Data) > 0 then
    S.WriteBuffer(Data[0], Length(Data));
end;

procedure StreamWriteSpaces(S: TMemoryStream; Count: Integer);
var
  Space: Byte;
begin
  Space := Ord(' ');
  while Count > 0 do
  begin
    S.WriteBuffer(Space, 1);
    Dec(Count);
  end;
end;

constructor TSavBuilder.Create(ADB: TSPSSDatabase; AStream: TFileStream);
begin
  inherited Create;
  FDB := ADB;
  FStream := AStream;
end;

procedure TSavBuilder.WriteI32(Value: Int32);
begin
  FStream.WriteBuffer(Value, SizeOf(Value));
end;

procedure TSavBuilder.WriteI64(Value: Int64);
begin
  FStream.WriteBuffer(Value, SizeOf(Value));
end;

procedure TSavBuilder.WriteU64(Value: UInt64);
begin
  FStream.WriteBuffer(Value, SizeOf(Value));
end;

procedure TSavBuilder.WriteDouble(Value: Double);
begin
  FStream.WriteBuffer(Value, SizeOf(Value));
end;

procedure TSavBuilder.WriteSpaces(Count: Integer);
const
  BufSize = 256;
var
  Buf: array[0..BufSize - 1] of Byte;
  N: Integer;
begin
  if Count <= 0 then
    Exit;
  FillChar(Buf[0], BufSize, Ord(' '));
  while Count > 0 do
  begin
    N := Count;
    if N > BufSize then
      N := BufSize;
    FStream.WriteBuffer(Buf[0], N);
    Dec(Count, N);
  end;
end;

procedure TSavBuilder.WritePaddedBytes(const Data: TBytes; TotalLen: Integer);
begin
  if TotalLen <= 0 then
    Exit;
  if Length(Data) > 0 then
  begin
    if Length(Data) >= TotalLen then
      FStream.WriteBuffer(Data[0], TotalLen)
    else
      FStream.WriteBuffer(Data[0], Length(Data));
  end;
  if Length(Data) < TotalLen then
    WriteSpaces(TotalLen - Length(Data));
end;

procedure TSavBuilder.WritePaddedAscii(const S: string; TotalLen: Integer);
var
  Data: TBytes;
begin
  Data := TEncoding.ASCII.GetBytes(S);
  WritePaddedBytes(Data, TotalLen);
end;

procedure TSavBuilder.WriteName8(const S: string);
var
  Data: TBytes;
begin
  Data := Utf8LimitedBytes(S, 8);
  WritePaddedBytes(Data, 8);
end;

procedure TSavBuilder.WriteInfoHeader(Subtype, Size, Count: Int32);
begin
  WriteI32(7);
  WriteI32(Subtype);
  WriteI32(Size);
  WriteI32(Count);
end;

procedure TSavBuilder.WriteVariableRecord(TypeCode: Int32; HasLabel: Boolean;
  NMissing: Int32; PrintFormat: Int32; const ShortName: string);
var
  HasLabelInt: Int32;
begin
  if HasLabel then
    HasLabelInt := 1
  else
    HasLabelInt := 0;
  WriteI32(2);
  WriteI32(TypeCode);
  WriteI32(HasLabelInt);
  WriteI32(NMissing);
  WriteI32(PrintFormat);
  WriteI32(PrintFormat);
  WriteName8(ShortName);
end;

procedure TSavBuilder.WriteContinuationRecords(Count: Integer);
var
  I: Integer;
begin
  for I := 1 to Count do
    WriteVariableRecord(-1, False, 0, SAV_CONTINUATION_FORMAT, '');
end;

procedure TSavBuilder.WriteVariableLabel(const S: string);
var
  Data: TBytes;
  LabelLen, PaddedLen: Int32;
begin
  Data := Utf8LimitedBytes(S, SPSS_MAX_VAR_LABEL_BYTES);
  LabelLen := Length(Data);
  if LabelLen = 0 then
    Exit;
  WriteI32(LabelLen);
  PaddedLen := ((LabelLen + 3) div 4) * 4;
  WritePaddedBytes(Data, PaddedLen);
end;

procedure TSavBuilder.WriteShortStringFixed8(const S: string);
var
  Data: TBytes;
begin
  Data := Utf8LimitedBytes(S, 8);
  WritePaddedBytes(Data, 8);
end;

procedure TSavBuilder.BuildLayout;
var
  N, I, K, FallbackCounter, SegCounter, Segments: Integer;
  V: TSPSSVariable;
  Used: TDictionary<string, Byte>;
  Short, Stem: string;
  Ghosts: TArray<string>;
begin
  N := FDB.FVariables.Count;
  SetLength(FLayout, N);
  FRowLen := 0;
  Used := TDictionary<string, Byte>.Create;
  try
    FallbackCounter := 1;
    for I := 0 to N - 1 do
    begin
      V := FDB.FVariables[I];
      FLayout[I].Segments := SegmentCount(V);
      FLayout[I].StorageWidth := StorageWidthOf(V);
      FLayout[I].Offset := FRowLen;
      FLayout[I].DictIndex := 1 + FRowLen div 8;
      Inc(FRowLen, FLayout[I].StorageWidth);
      Short := Uppercase(Copy(V.Name, 1, 8));
      if Used.ContainsKey(Short) then
        Short := GenerateUniqueName('V', FallbackCounter, Used)
      else
        Used.Add(Short, 0);
      FLayout[I].ShortName := Short;
    end;
    for I := 0 to N - 1 do
    begin
      Segments := FLayout[I].Segments;
      if Segments <= 1 then
        Continue;
      V := FDB.FVariables[I];
      SetLength(Ghosts, Segments);
      Ghosts[0] := '';
      Stem := Uppercase(Copy(V.Name, 1, 5));
      SegCounter := 0;
      for K := 1 to Segments - 1 do
        Ghosts[K] := GenerateUniqueName(Stem, SegCounter, Used);
      FLayout[I].GhostNames := Ghosts;
    end;
  finally
    Used.Free;
  end;
end;

procedure TSavBuilder.WriteHeader;
var
  Y, M, D: Word;
  DateText: string;
  N: Integer;
begin
  WritePaddedAscii('$FL2', 4);
  WritePaddedAscii('@(#) SPSS DATA FILE - Delphi SPSSDatabase', 60);
  WriteI32(2);
  WriteI32(FRowLen div 8);
  WriteI32(0);
  WriteI32(0);
  N := FDB.FCases.Count;
  WriteI32(N);
  WriteDouble(100.0);
  DecodeDate(Now, Y, M, D);
  DateText := Format('%.2d %s %.2d', [D, MonthNames[M], Y mod 100]);
  WritePaddedAscii(DateText, 9);
  DateText := Format('%.2d:%.2d:%.2d', [HourOf(Now), MinuteOf(Now), SecondOf(Now)]);
  WritePaddedAscii(DateText, 8);
  WritePaddedBytes(Utf8LimitedBytes(FDB.FFileLabel, 64), 64);
  WriteSpaces(3);
end;

procedure TSavBuilder.WriteVariableRecords;
var
  I, K, NMiss, Extra: Integer;
  V: TSPSSVariable;
  SegW: Integer;
begin
  for I := 0 to FDB.FVariables.Count - 1 do
  begin
    V := FDB.FVariables[I];
    if not V.IsString then
    begin
      NMiss := 0;
      case V.FMissingKind of
        mkValues: NMiss := Length(V.FMissingValues);
        mkRange: NMiss := -2;
        mkRangeWithValue: NMiss := -3;
      end;
      WriteVariableRecord(0, V.FLabelText <> '', NMiss,
        EncodeFormat(V.Format, V.Width, V.Decimals), FLayout[I].ShortName);
      if V.FLabelText <> '' then
        WriteVariableLabel(V.FLabelText);
      if V.FMissingKind in [mkRange, mkRangeWithValue] then
      begin
        WriteDouble(V.FMissingFrom);
        WriteDouble(V.FMissingTo);
        if V.FMissingKind = mkRangeWithValue then
          WriteDouble(V.FMissingRangeValue);
      end
      else if V.FMissingKind = mkValues then
        for K := 0 to High(V.FMissingValues) do
          WriteDouble(V.FMissingValues[K]);
    end
    else if V.Width <= 255 then
    begin
      NMiss := 0;
      if (V.Width <= 8) and (V.FMissingKind = mkValues) then
        NMiss := Length(V.FMissingTexts);
      WriteVariableRecord(V.Width, V.FLabelText <> '', NMiss,
        EncodeFormat(ftString, V.Width, 0), FLayout[I].ShortName);
      if V.FLabelText <> '' then
        WriteVariableLabel(V.FLabelText);
      if (V.Width <= 8) and (V.FMissingKind = mkValues) then
        for K := 0 to High(V.FMissingTexts) do
          WriteShortStringFixed8(V.FMissingTexts[K]);
      Extra := FLayout[I].StorageWidth div 8 - 1;
      WriteContinuationRecords(Extra);
    end
    else
    begin
      WriteVariableRecord(255, V.FLabelText <> '', 0,
        EncodeFormat(ftString, 255, 0), FLayout[I].ShortName);
      if V.FLabelText <> '' then
        WriteVariableLabel(V.FLabelText);
      Extra := FLayout[I].StorageWidth div 8 - 1;
      if Extra > 31 then
        Extra := 31;
      WriteContinuationRecords(Extra);
      for K := 1 to FLayout[I].Segments - 1 do
      begin
        SegW := SegmentWidth(V, K);
        WriteVariableRecord(SegW, False, 0,
          EncodeFormat(ftString, SegW, 0), FLayout[I].GhostNames[K]);
        Extra := (SegW + 7) div 8 - 1;
        WriteContinuationRecords(Extra);
      end;
    end;
  end;
end;

procedure TSavBuilder.WriteValueLabelRecords;
var
  I, J, LabelLen, PadLen: Integer;
  V: TSPSSVariable;
  VL: TSPSSValueLabel;
  LabelBytes: TBytes;
  LenByte: Byte;
begin
  for I := 0 to FDB.FVariables.Count - 1 do
  begin
    V := FDB.FVariables[I];
    if V.IsString and (V.Width > 8) then
      Continue;
    if Length(V.FValueLabels) = 0 then
      Continue;
    WriteI32(3);
    WriteI32(Length(V.FValueLabels));
    for J := 0 to High(V.FValueLabels) do
    begin
      VL := V.FValueLabels[J];
      if V.IsString then
        WriteShortStringFixed8(VL.Value.Text)
      else
        WriteDouble(VL.Value.Number);
      LabelBytes := Utf8Bytes(VL.LabelText);
      LabelLen := Length(LabelBytes);
      LenByte := Byte(LabelLen);
      FStream.WriteBuffer(LenByte, 1);
      PadLen := ((LabelLen + 1 + 7) div 8) * 8 - (LabelLen + 1);
      WritePaddedBytes(LabelBytes, LabelLen + PadLen);
    end;
    WriteI32(4);
    WriteI32(1);
    WriteI32(FLayout[I].DictIndex);
  end;
end;

procedure TSavBuilder.WriteDocumentRecord;
var
  I: Integer;
  Data: TBytes;
begin
  if FDB.FNotes.Count = 0 then
    Exit;
  WriteI32(6);
  WriteI32(FDB.FNotes.Count);
  for I := 0 to FDB.FNotes.Count - 1 do
  begin
    Data := Utf8LimitedBytes(FDB.FNotes[I], SPSS_DOC_LINE_BYTES);
    WritePaddedBytes(Data, SPSS_DOC_LINE_BYTES);
  end;
end;

procedure TSavBuilder.WriteIntegerInfoRecord;
begin
  WriteInfoHeader(3, 4, 8);
  WriteI32(20);
  WriteI32(0);
  WriteI32(0);
  WriteI32(-1);
  WriteI32(1);
  WriteI32(1);
  WriteI32(2);
  WriteI32(65001);
end;

procedure TSavBuilder.WriteFloatingPointInfoRecord;
begin
  WriteInfoHeader(4, 8, 3);
  WriteU64(SAV_SYSMIS_BITS);
  WriteU64(SAV_HIGHEST_BITS);
  WriteU64(SAV_LOWEST_BITS);
end;

procedure TSavBuilder.WriteEncodingRecord;
begin
  WriteInfoHeader(20, 1, 5);
  WritePaddedAscii('UTF-8', 5);
end;

procedure TSavBuilder.WriteDisplayRecord;
var
  I, K, TotalSegments, DW: Integer;
  V: TSPSSVariable;
begin
  TotalSegments := 0;
  for I := 0 to FDB.FVariables.Count - 1 do
    Inc(TotalSegments, FLayout[I].Segments);
  WriteInfoHeader(11, 4, 3 * TotalSegments);
  for I := 0 to FDB.FVariables.Count - 1 do
  begin
    V := FDB.FVariables[I];
    DW := V.DisplayWidth;
    if DW <= 0 then
      DW := 8;
    for K := 1 to FLayout[I].Segments do
    begin
      WriteI32(MeasureCode(V.Measure));
      WriteI32(DW);
      WriteI32(AlignmentCode(V.Alignment));
    end;
  end;
end;

procedure TSavBuilder.WriteLongVarNameRecord;
var
  I: Integer;
  S: string;
  Data: TBytes;
begin
  S := '';
  for I := 0 to FDB.FVariables.Count - 1 do
  begin
    if S <> '' then
      S := S + #9;
    S := S + FLayout[I].ShortName + '=' + FDB.FVariables[I].Name;
  end;
  if S = '' then
    Exit;
  Data := Utf8Bytes(S);
  WriteInfoHeader(13, 1, Length(Data));
  if Length(Data) > 0 then
    FStream.WriteBuffer(Data[0], Length(Data));
end;

procedure TSavBuilder.WriteVeryLongStringRecord;
var
  I: Integer;
  Payload: TMemoryStream;
  V: TSPSSVariable;
  Entry: string;
  Data, Sep: TBytes;
begin
  Payload := TMemoryStream.Create;
  try
    SetLength(Sep, 2);
    Sep[0] := 0;
    Sep[1] := 9;
    for I := 0 to FDB.FVariables.Count - 1 do
    begin
      V := FDB.FVariables[I];
      if (not V.IsString) or (V.Width <= 255) then
        Continue;
      Entry := FLayout[I].ShortName + '=' + Format('%.5d', [V.Width mod 100000]);
      Data := TEncoding.ASCII.GetBytes(Entry);
      StreamWriteBytes(Payload, Data);
      StreamWriteBytes(Payload, Sep);
    end;
    if Payload.Size > 0 then
    begin
      WriteInfoHeader(14, 1, Int32(Payload.Size));
      Payload.Position := 0;
      FStream.CopyFrom(Payload, Payload.Size);
    end;
  finally
    Payload.Free;
  end;
end;

procedure TSavBuilder.WriteLongStringValueLabelsRecord;
var
  I, J, NameLen, Width, Count, ValueLen, LabelLen: Integer;
  Payload: TMemoryStream;
  V: TSPSSVariable;
  NameBytes, KeyBytes, LabelBytes: TBytes;
begin
  Payload := TMemoryStream.Create;
  try
    for I := 0 to FDB.FVariables.Count - 1 do
    begin
      V := FDB.FVariables[I];
      if (not V.IsString) or (V.Width <= 8) or (Length(V.FValueLabels) = 0) then
        Continue;
      NameBytes := Utf8Bytes(V.Name);
      NameLen := Length(NameBytes);
      Width := V.Width;
      Count := Length(V.FValueLabels);
      StreamWriteI32(Payload, NameLen);
      StreamWriteBytes(Payload, NameBytes);
      StreamWriteI32(Payload, Width);
      StreamWriteI32(Payload, Count);
      for J := 0 to Count - 1 do
      begin
        KeyBytes := Utf8Bytes(V.FValueLabels[J].Value.Text);
        ValueLen := Width;
        LabelBytes := Utf8Bytes(V.FValueLabels[J].LabelText);
        LabelLen := Length(LabelBytes);
        StreamWriteI32(Payload, ValueLen);
        StreamWriteBytes(Payload, KeyBytes);
        if Length(KeyBytes) < Width then
          StreamWriteSpaces(Payload, Width - Length(KeyBytes));
        StreamWriteI32(Payload, LabelLen);
        StreamWriteBytes(Payload, LabelBytes);
      end;
    end;
    if Payload.Size > 0 then
    begin
      WriteInfoHeader(21, 1, Int32(Payload.Size));
      Payload.Position := 0;
      FStream.CopyFrom(Payload, Payload.Size);
    end;
  finally
    Payload.Free;
  end;
end;

procedure TSavBuilder.WriteLongStringMissingValuesRecord;
var
  I, J, NameLen, Count: Integer;
  Payload: TMemoryStream;
  V: TSPSSVariable;
  NameBytes, TextBytes: TBytes;
  CountByte: Byte;
  ValueLen: Int32;
begin
  Payload := TMemoryStream.Create;
  try
    for I := 0 to FDB.FVariables.Count - 1 do
    begin
      V := FDB.FVariables[I];
      if (not V.IsString) or (V.Width <= 8) then
        Continue;
      if (V.FMissingKind <> mkValues) or (Length(V.FMissingTexts) = 0) then
        Continue;
      NameBytes := Utf8Bytes(V.Name);
      NameLen := Length(NameBytes);
      Count := Length(V.FMissingTexts);
      CountByte := Byte(Count);
      ValueLen := 8;
      StreamWriteI32(Payload, NameLen);
      StreamWriteBytes(Payload, NameBytes);
      Payload.WriteBuffer(CountByte, 1);
      StreamWriteI32(Payload, ValueLen);
      for J := 0 to Count - 1 do
      begin
        TextBytes := Utf8LimitedBytes(V.FMissingTexts[J], 8);
        StreamWriteBytes(Payload, TextBytes);
        if Length(TextBytes) < 8 then
          StreamWriteSpaces(Payload, 8 - Length(TextBytes));
      end;
    end;
    if Payload.Size > 0 then
    begin
      WriteInfoHeader(22, 1, Int32(Payload.Size));
      Payload.Position := 0;
      FStream.CopyFrom(Payload, Payload.Size);
    end;
  finally
    Payload.Free;
  end;
end;

procedure TSavBuilder.WriteExtendedFormatsRecord;
var
  I, NameLen: Integer;
  Payload: TMemoryStream;
  V: TSPSSVariable;
  NameBytes: TBytes;
  Fmt: Int32;
begin
  Payload := TMemoryStream.Create;
  try
    for I := 0 to FDB.FVariables.Count - 1 do
    begin
      V := FDB.FVariables[I];
      if V.IsString or (not (V.Format in [ftMTime, ftYmdHms])) then
        Continue;
      NameBytes := Utf8Bytes(V.Name);
      NameLen := Length(NameBytes);
      Fmt := EncodeExtendedFormat(V.Format, V.Width, V.Decimals);
      StreamWriteI32(Payload, NameLen);
      StreamWriteBytes(Payload, NameBytes);
      StreamWriteI32(Payload, Fmt);
      StreamWriteI32(Payload, Fmt);
    end;
    if Payload.Size > 0 then
    begin
      WriteInfoHeader(25, 1, Int32(Payload.Size));
      Payload.Position := 0;
      FStream.CopyFrom(Payload, Payload.Size);
    end;
  finally
    Payload.Free;
  end;
end;

procedure TSavBuilder.WriteNumberOfCasesRecord;
begin
  WriteInfoHeader(16, 8, 2);
  WriteI64(1);
  WriteI64(FDB.FCases.Count);
end;

procedure TSavBuilder.WriteTerminationRecord;
begin
  WriteI32(999);
  WriteI32(0);
end;

procedure TSavBuilder.WriteData;
var
  C, I, Off, SrcPos, DstPos: Integer;
  CaseVals: TSPSSValueArray;
  Row: TBytes;
  V: TSPSSVariable;
  Val: TSPSSValue;
  D: Double;
  Bits: UInt64;
  B: TBytes;
begin
  for C := 0 to FDB.FCases.Count - 1 do
  begin
    CaseVals := FDB.FCases[C];
    SetLength(Row, FRowLen);
    if FRowLen > 0 then
      FillChar(Row[0], FRowLen, Ord(' '));
    for I := 0 to FDB.FVariables.Count - 1 do
    begin
      V := FDB.FVariables[I];
      Val := CaseVals[I];
      Off := FLayout[I].Offset;
      if not V.IsString then
      begin
        if Val.IsMissing then
        begin
          Bits := SAV_SYSMIS_BITS;
          Move(Bits, Row[Off], SizeOf(Bits));
        end
        else
        begin
          D := Val.Number;
          Move(D, Row[Off], SizeOf(D));
        end;
      end
      else if not Val.IsMissing then
      begin
        B := Utf8LimitedBytes(Val.Text, V.Width);
        if V.Width <= 255 then
        begin
          if Length(B) > 0 then
            Move(B[0], Row[Off], Length(B));
        end
        else
        begin
          SrcPos := 0;
          DstPos := 0;
          while Length(B) - SrcPos > 255 do
          begin
            Move(B[SrcPos], Row[Off + DstPos], 255);
            Inc(SrcPos, 255);
            Inc(DstPos, 256);
          end;
          if SrcPos < Length(B) then
            Move(B[SrcPos], Row[Off + DstPos], Length(B) - SrcPos);
        end;
      end;
    end;
    if FRowLen > 0 then
      FStream.WriteBuffer(Row[0], FRowLen);
  end;
end;

procedure TSavBuilder.Build;
begin
  BuildLayout;
  WriteHeader;
  WriteVariableRecords;
  WriteValueLabelRecords;
  WriteDocumentRecord;
  WriteIntegerInfoRecord;
  WriteFloatingPointInfoRecord;
  WriteDisplayRecord;
  WriteLongVarNameRecord;
  WriteVeryLongStringRecord;
  WriteNumberOfCasesRecord;
  WriteEncodingRecord;
  WriteLongStringValueLabelsRecord;
  WriteLongStringMissingValuesRecord;
  WriteExtendedFormatsRecord;
  WriteTerminationRecord;
  WriteData;
end;

function BuildRawSyntax(ADB: TSPSSDatabase; const ADataPathForSyntax: string): string;
const
  CRLF = #13#10;
var
  I, J, DW: Integer;
  V: TSPSSVariable;
  Line, Item, Key, S: string;
  VL: TSPSSValueLabel;

  procedure AppendItem(const AnItem: string);
  begin
    if (Length(Line) > 3) and (Length(Line) + Length(AnItem) > 100) then
    begin
      Result := Result + Line + CRLF;
      Line := '   ';
    end;
    Line := Line + AnItem;
  end;

begin
  Result := '';
  Result := Result + 'DATA LIST FILE=' + QuoteSPSS(ADataPathForSyntax) + ' FIXED RECORDS=1' + CRLF;
  Line := ' /';
  for I := 0 to ADB.FVariables.Count - 1 do
  begin
    V := ADB.FVariables[I];
    AppendItem(' ' + V.Name + ' (' + FormatSpecName(V) + ')');
  end;
  Result := Result + Line + '.' + CRLF;
  Result := Result + 'EXECUTE.' + CRLF;

  Line := 'FORMAT';
  for I := 0 to ADB.FVariables.Count - 1 do
  begin
    V := ADB.FVariables[I];
    if V.IsString then
      Continue;
    if ((V.Format = ftNumeric) and (V.Decimals > 0)) or
       (V.Format in [ftComma, ftDot, ftDollar, ftPercent]) then
      AppendItem(' ' + V.Name + ' (' + FormatSpecName(V) + ')');
  end;
  if Line <> 'FORMAT' then
    Result := Result + Line + '.' + CRLF;

  if ADB.FFileLabel <> '' then
    Result := Result + 'FILE LABEL ' + QuoteSPSS(ADB.FFileLabel) + '.' + CRLF;

  Line := 'VARIABLE WIDTH';
  for I := 0 to ADB.FVariables.Count - 1 do
  begin
    V := ADB.FVariables[I];
    DW := V.DisplayWidth;
    if DW <= 0 then
      DW := 8;
    AppendItem(' ' + V.Name + ' (' + IntToStr(DW) + ')');
  end;
  Result := Result + Line + '.' + CRLF;

  Line := 'VARIABLE ALIGNMENT';
  for I := 0 to ADB.FVariables.Count - 1 do
  begin
    V := ADB.FVariables[I];
    if V.Alignment <> DefaultAlignment(V) then
      AppendItem(' ' + V.Name + ' (' + AlignmentSyntaxName(V.Alignment) + ')');
  end;
  if Line <> 'VARIABLE ALIGNMENT' then
    Result := Result + Line + '.' + CRLF;

  for I := 0 to ADB.FVariables.Count - 1 do
  begin
    V := ADB.FVariables[I];
    if V.FLabelText <> '' then
      Result := Result + 'VARIABLE LABELS ' + V.Name + ' ' + QuoteSPSS(V.FLabelText) + '.' + CRLF;
  end;

  for I := 0 to ADB.FVariables.Count - 1 do
  begin
    V := ADB.FVariables[I];
    if Length(V.FValueLabels) = 0 then
      Continue;
    Line := 'VALUE LABELS ' + V.Name;
    for J := 0 to High(V.FValueLabels) do
    begin
      VL := V.FValueLabels[J];
      if V.IsString then
        Key := QuoteSPSS(VL.Value.Text)
      else
        Key := GeneralNumberText(VL.Value.Number);
      AppendItem(' ' + Key + ' ' + QuoteSPSS(VL.LabelText));
    end;
    Result := Result + Line + '.' + CRLF;
  end;

  for I := 0 to ADB.FVariables.Count - 1 do
  begin
    V := ADB.FVariables[I];
    if V.FMissingKind = mkNone then
      Continue;
    S := '';
    if V.IsString then
    begin
      for J := 0 to High(V.FMissingTexts) do
      begin
        if S <> '' then
          S := S + ', ';
        S := S + QuoteSPSS(V.FMissingTexts[J]);
      end;
    end
    else
    begin
      case V.FMissingKind of
        mkValues:
          for J := 0 to High(V.FMissingValues) do
          begin
            if S <> '' then
              S := S + ', ';
            S := S + GeneralNumberText(V.FMissingValues[J]);
          end;
        mkRange:
          S := GeneralNumberText(V.FMissingFrom) + ' THRU ' + GeneralNumberText(V.FMissingTo);
        mkRangeWithValue:
          S := GeneralNumberText(V.FMissingFrom) + ' THRU ' + GeneralNumberText(V.FMissingTo) +
            ', ' + GeneralNumberText(V.FMissingRangeValue);
      end;
    end;
    Result := Result + 'MISSING VALUES ' + V.Name + ' (' + S + ').' + CRLF;
  end;

  for I := 0 to ADB.FVariables.Count - 1 do
    Result := Result + 'VARIABLE LEVEL ' + ADB.FVariables[I].Name + ' (' +
      MeasureSyntaxName(ADB.FVariables[I].Measure) + ').' + CRLF;
end;

procedure WriteUtf8File(const AFileName, AText: string);
var
  FS: TFileStream;
  Data: TBytes;
begin
  FS := TFileStream.Create(AFileName, fmCreate);
  try
    Data := Utf8Bytes(AText);
    if Length(Data) > 0 then
      FS.WriteBuffer(Data[0], Length(Data));
  finally
    FS.Free;
  end;
end;

constructor TSPSSDatabase.Create;
begin
  inherited Create;
  FVariables := TObjectList<TSPSSVariable>.Create(True);
  FCases := TList<TSPSSValueArray>.Create;
  FNotes := TStringList.Create;
  FFileLabel := '';
end;

destructor TSPSSDatabase.Destroy;
begin
  FNotes.Free;
  FCases.Free;
  FVariables.Free;
  inherited Destroy;
end;

function TSPSSDatabase.GetVariable(Index: Integer): TSPSSVariable;
begin
  Result := FVariables[Index];
end;

function TSPSSDatabase.GetVariableCount: Integer;
begin
  Result := FVariables.Count;
end;

function TSPSSDatabase.GetCaseCount: Integer;
begin
  Result := FCases.Count;
end;

function TSPSSDatabase.GetCase(Index: Integer): TSPSSValueArray;
begin
  Result := FCases[Index];
end;

procedure TSPSSDatabase.SetFileLabel(const Value: string);
begin
  FFileLabel := Value;
end;

function TSPSSDatabase.AddVariable(const AName: string; AFormat: TSPSSFormatType;
  AWidth: Integer; ADecimals: Integer; const ALabelText: string): TSPSSVariable;
var
  I, DefW, DefD: Integer;
begin
  if FCases.Count > 0 then
    raise EInvalidSPSSData.Create('Cannot add variables after cases have been added; call ClearCases first');
  ValidateVariableName(AName);
  for I := 0 to FVariables.Count - 1 do
    if SameText(FVariables[I].Name, AName) then
      raise EInvalidSPSSData.CreateFmt('Variable "%s" is already defined', [AName]);
  if AFormat = ftString then
  begin
    if (AWidth < 1) or (AWidth > SPSS_MAX_STRING_WIDTH) then
      raise EInvalidSPSSData.CreateFmt('String width must be between 1 and %d', [SPSS_MAX_STRING_WIDTH]);
    ADecimals := 0;
  end
  else
  begin
    if AFormat = ftAuto then
      AFormat := ftNumeric;
    GetFormatDefaults(AFormat, DefW, DefD);
    if AWidth <= 0 then
      AWidth := DefW;
    if ADecimals < 0 then
      ADecimals := DefD;
    if IsDateFormat(AFormat) then
      ADecimals := 0;
    if (AWidth < 1) or (AWidth > 255) then
      raise EInvalidSPSSData.Create('Numeric format width must be between 1 and 255');
    if (ADecimals < 0) or (ADecimals > 255) then
      raise EInvalidSPSSData.Create('Numeric format decimals must be between 0 and 255');
  end;
  Result := TSPSSVariable.Create(AName, AFormat, AWidth, ADecimals, ALabelText);
  FVariables.Add(Result);
end;

function TSPSSDatabase.AddNumeric(const AName: string; AFormat: TSPSSFormatType;
  AWidth: Integer; ADecimals: Integer; const ALabelText: string): TSPSSVariable;
begin
  if AFormat = ftString then
    raise EInvalidSPSSData.Create('AddNumeric cannot be used with ftString; use AddString');
  Result := AddVariable(AName, AFormat, AWidth, ADecimals, ALabelText);
end;

function TSPSSDatabase.AddString(const AName: string; AWidth: Integer;
  const ALabelText: string): TSPSSVariable;
begin
  Result := AddVariable(AName, ftString, AWidth, 0, ALabelText);
end;

function TSPSSDatabase.AddCase(const AValues: array of TSPSSValue): Integer;
var
  I: Integer;
  V: TSPSSVariable;
  Values: TSPSSValueArray;
begin
  if FVariables.Count = 0 then
    raise EInvalidSPSSData.Create('Cannot add a case before defining variables');
  if Length(AValues) <> FVariables.Count then
    raise EInvalidSPSSData.CreateFmt('Case has %d values; expected %d', [Length(AValues), FVariables.Count]);
  for I := 0 to FVariables.Count - 1 do
  begin
    V := FVariables[I];
    if V.IsString then
    begin
      if not AValues[I].IsMissing then
      begin
        if not AValues[I].IsText then
          raise EInvalidSPSSData.CreateFmt('Numeric value supplied for string variable %s', [V.Name]);
      end;
    end
    else
    begin
      if not AValues[I].IsMissing then
      begin
        if AValues[I].IsText then
          raise EInvalidSPSSData.CreateFmt('Text value supplied for numeric variable %s', [V.Name]);
        if not IsFiniteNumber(AValues[I].Number) then
          raise EInvalidSPSSData.CreateFmt('Non-finite value supplied for numeric variable %s', [V.Name]);
      end;
    end;
  end;
  SetLength(Values, Length(AValues));
  for I := 0 to High(AValues) do
    Values[I] := AValues[I];
  FCases.Add(Values);
  Result := FCases.Count - 1;
end;

procedure TSPSSDatabase.ClearCases;
begin
  FCases.Clear;
end;

procedure TSPSSDatabase.Clear;
begin
  FCases.Clear;
  FVariables.Clear;
  FNotes.Clear;
  FFileLabel := '';
end;

procedure TSPSSDatabase.SaveToSav(const AFileName: string);
var
  FS: TFileStream;
  Builder: TSavBuilder;
begin
  if Trim(AFileName) = '' then
    raise EInvalidSPSSData.Create('SAV file name cannot be empty');
  ValidateDatabaseForSave(Self, False);
  FS := nil;
  try
    FS := TFileStream.Create(AFileName, fmCreate);
    Builder := TSavBuilder.Create(Self, FS);
    try
      Builder.Build;
    finally
      Builder.Free;
    end;
    FS.Free;
    FS := nil;
  except
    FS.Free;
    if FileExists(AFileName) then
      DeleteFile(AFileName);
    raise;
  end;
end;

procedure TSPSSDatabase.SaveToRaw(const ADataFileName, ASyntaxFileName: string);
var
  DataPath, SyntaxPath, Syn: string;
  FS: TFileStream;
  C, I: Integer;
  CaseVals: TSPSSValueArray;
  FieldBytes, CRLF: TBytes;
  SyntaxWritten: Boolean;
begin
  if Trim(ADataFileName) = '' then
    raise EInvalidSPSSData.Create('Raw data file name cannot be empty');
  if Trim(ASyntaxFileName) = '' then
    raise EInvalidSPSSData.Create('Syntax file name cannot be empty');
  ValidateDatabaseForSave(Self, True);
  DataPath := ExpandFileName(ADataFileName);
  SyntaxPath := ExpandFileName(ASyntaxFileName);
  Syn := BuildRawSyntax(Self, StringReplace(DataPath, '\', '/', [rfReplaceAll]));
  FS := nil;
  SyntaxWritten := False;
  try
    FS := TFileStream.Create(DataPath, fmCreate);
    SetLength(CRLF, 2);
    CRLF[0] := 13;
    CRLF[1] := 10;
    for C := 0 to FCases.Count - 1 do
    begin
      CaseVals := FCases[C];
      for I := 0 to FVariables.Count - 1 do
      begin
        FieldBytes := RenderRawField(FVariables[I], CaseVals[I]);
        if Length(FieldBytes) > 0 then
          FS.WriteBuffer(FieldBytes[0], Length(FieldBytes));
      end;
      FS.WriteBuffer(CRLF[0], 2);
    end;
    FS.Free;
    FS := nil;
    SyntaxWritten := True;
    WriteUtf8File(SyntaxPath, Syn);
  except
    FS.Free;
    if FileExists(DataPath) then
      DeleteFile(DataPath);
    if SyntaxWritten and FileExists(SyntaxPath) then
      DeleteFile(SyntaxPath);
    raise;
  end;
end;

end.
