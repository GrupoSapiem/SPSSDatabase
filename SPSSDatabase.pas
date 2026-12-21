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
    procedure ValidateCaseValues(const AValues: array of TSPSSValue);
    function CreateVariable(const AName: string; AFormat: TSPSSFormatType;
      AWidth, ADecimals: Integer; const ALabelText: string): TSPSSVariable;
  public
    constructor Create;
    destructor Destroy; override;
    function AddVariable(const AName: string; AFormat: TSPSSFormatType = ftAuto;
      AWidth: Integer = 0; ADecimals: Integer = -1;
      const ALabelText: string = ''): TSPSSVariable;
    function InsertVariable(Index: Integer; const AName: string;
      AFormat: TSPSSFormatType = ftAuto; AWidth: Integer = 0;
      ADecimals: Integer = -1; const ALabelText: string = ''): TSPSSVariable;
    function AddNumeric(const AName: string; AFormat: TSPSSFormatType = ftNumeric;
      AWidth: Integer = 0; ADecimals: Integer = -1;
      const ALabelText: string = ''): TSPSSVariable;
    function InsertNumeric(Index: Integer; const AName: string;
      AFormat: TSPSSFormatType = ftNumeric; AWidth: Integer = 0;
      ADecimals: Integer = -1; const ALabelText: string = ''): TSPSSVariable;
    function AddString(const AName: string; AWidth: Integer;
      const ALabelText: string = ''): TSPSSVariable;
    function InsertString(Index: Integer; const AName: string; AWidth: Integer;
      const ALabelText: string = ''): TSPSSVariable;
    procedure RenameVariable(Index: Integer; const ANewName: string);
    procedure SetVariableFormat(Index: Integer; AFormat: TSPSSFormatType;
      AWidth: Integer = 0; ADecimals: Integer = -1);
    procedure DeleteVariable(Index: Integer);
    procedure MoveVariable(FromIndex, ToIndex: Integer);
    function AddCase(const AValues: array of TSPSSValue): Integer;
    procedure SetCase(Index: Integer; const AValues: array of TSPSSValue);
    procedure DeleteCase(Index: Integer);
    procedure ClearCases;
    procedure Clear;
    procedure LoadFromSav(const AFileName: string);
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

function Utf8TruncateText(const S: string; MaxBytes: Integer): string;
var
  Bytes: TBytes;
begin
  Bytes := Utf8LimitedBytes(S, MaxBytes);
  Result := TEncoding.UTF8.GetString(Bytes);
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

function LEI32(const Data: TBytes; Offset: Integer): Int32;
begin
  Move(Data[Offset], Result, SizeOf(Result));
end;

function LEI64(const Data: TBytes; Offset: Integer): Int64;
begin
  Move(Data[Offset], Result, SizeOf(Result));
end;

function LEDouble(const Data: TBytes; Offset: Integer): Double;
begin
  Move(Data[Offset], Result, SizeOf(Result));
end;

function SavFmtCode(Fmt: Int32): Integer;
begin
  Result := (Cardinal(Fmt) shr 16) and $FF;
end;

function SavFmtWidth(Fmt: Int32): Integer;
begin
  Result := (Cardinal(Fmt) shr 8) and $FF;
end;

function SavFmtDecimals(Fmt: Int32): Integer;
begin
  Result := Cardinal(Fmt) and $FF;
end;

function SavFormatFromCode(Code: Integer): TSPSSFormatType;
begin
  case Code of
    1: Result := ftString;
    3: Result := ftComma;
    4: Result := ftDollar;
    5: Result := ftNumeric;
    17: Result := ftScientific;
    20: Result := ftDate;
    21: Result := ftTime;
    22: Result := ftDateTime;
    23: Result := ftADate;
    24: Result := ftJDate;
    25: Result := ftDTime;
    26: Result := ftWkDay;
    27: Result := ftMonth;
    28: Result := ftMoyr;
    29: Result := ftQyr;
    30: Result := ftWkyr;
    31: Result := ftPercent;
    32: Result := ftDot;
    38: Result := ftEDate;
    39: Result := ftSDate;
    85: Result := ftMTime;
    86: Result := ftYmdHms;
  else
    Result := ftNumeric;
  end;
end;

type
  TSavGroupRec = record
    HasLabel: Boolean;
    NMissRaw: Int32;
    PrintFmt: Int32;
    WriteFmt: Int32;
    ShortName: string;
    LabelText: string;
    StartSlot: Integer;
    Slots: Integer;
    IsString: Boolean;
    BaseWidth: Integer;
    MissingKind: TSPSSMissingKind;
    MissingValues: TArray<Double>;
    MissingTexts: TArray<string>;
    MissingFrom: Double;
    MissingTo: Double;
    MissingExtra: Double;
  end;

  TSavRawLabelEntry = record
    RawKey: UInt64;
    LabelText: string;
  end;

  TSavLabelBlock = record
    StartSlot: Integer;
    Entries: TArray<TSavRawLabelEntry>;
  end;

  TSavTextLabelEntry = record
    KeyText: string;
    LabelText: string;
  end;

  TSavLongLabelBlock = record
    Name: string;
    Width: Integer;
    Entries: TArray<TSavTextLabelEntry>;
  end;

  TSavLongMissingBlock = record
    Name: string;
    Texts: TArray<string>;
  end;

  TSavExtFmtEntry = record
    Name: string;
    PrintFmt: Int32;
    WriteFmt: Int32;
  end;

  TSavVarPlan = record
    GroupIndex: Integer;
    Segments: Integer;
    ShortName: string;
    Name: string;
    IsString: Boolean;
    Width: Integer;
    Format: TSPSSFormatType;
    Decimals: Integer;
    Variable: TSPSSVariable;
  end;

  TSavReader = class
  private
    FDB: TSPSSDatabase;
    FStream: TFileStream;
    FFileSize: Int64;
    FHeaderCaseSize: Int32;
    FCompression: Int32;
    FHeaderNCases: Int32;
    FExtNCases: Int64;
    FBias: Double;
    FSysmisBits: UInt64;
    FCandidateCodePage: Integer;
    FSubtypeEncoding: string;
    FCodePage: Integer;
    FEncoding: TEncoding;
    FOwnsEncoding: Boolean;
    FFileLabelRaw: TBytes;
    FFileLabel: string;
    FGroups: TArray<TSavGroupRec>;
    FPlans: TArray<TSavVarPlan>;
    FSlotCount: Integer;
    FDataStart: Int64;
    FResolvedNCases: Int64;
    FLabels: TArray<TSavLabelBlock>;
    FPendingLabels: TArray<TSavRawLabelEntry>;
    FLongLabels: TArray<TSavLongLabelBlock>;
    FLongMissing: TArray<TSavLongMissingBlock>;
    FExtFmts: TArray<TSavExtFmtEntry>;
    FDisplayValues: TArray<Int32>;
    FLongNames: TDictionary<string, string>;
    FVlsWidths: TDictionary<string, Integer>;
    FCtrlBlock: array[0..7] of Byte;
    FCtrlPos: Integer;
    FHasCtrlBlock: Boolean;
    FSlotBuf: TBytes;
    procedure RequireBytes(Count: Int64; const Ctx: string);
    procedure SkipBytes(Count: Int64; const Ctx: string);
    procedure ReadExact(var Buffer; Count: Integer; const Ctx: string);
    function ReadByteArray(Count: Integer; const Ctx: string): TBytes;
    function ReadI32(const Ctx: string): Int32;
    function ReadUInt64(const Ctx: string): UInt64;
    function ReadDouble(const Ctx: string): Double;
    function ReadByteVal(const Ctx: string): Byte;
    function BytesToText(const Data: TBytes; StartPos, Count: Integer;
      TrimLeft, TrimRight: Boolean): string;
    function TakeI32(const Data: TBytes; var Pos: Integer;
      const Ctx: string): Int32;
    procedure ReadHeader;
    procedure ScanEncoding;
    procedure InitEncoding;
    function ChooseCodePage: Integer;
    procedure ParseDictionary;
    procedure ParseVariableRecord;
    procedure ParseValueLabelRecord;
    procedure ParseValueLabelIndexRecord;
    procedure ParseDocumentRecord;
    procedure ParseExtensionRecord;
    procedure ParseLongNamesPayload(const Data: TBytes);
    procedure ParseVlsWidthsPayload(const Data: TBytes);
    procedure ParseLongLabelsPayload(const Data: TBytes);
    procedure ParseLongMissingPayload(const Data: TBytes);
    procedure ParseExtendedFormatsPayload(const Data: TBytes);
    function FindExtFormat(const AName: string; out AFmt: Int32): Boolean;
    procedure ResolveCaseCount;
    procedure BuildVariables;
    procedure AddLoadedLabel(V: TSPSSVariable; IsString: Boolean;
      const LabelText: string; RawKey: UInt64);
    procedure AddLoadedTextLabel(V: TSPSSVariable; IsString: Boolean;
      const KeyText, LabelText: string);
    procedure ReadData;
    procedure ReadUncompressedCases;
    procedure ReadCompressedCases;
    function NextCompressedSlot: Boolean;
    function ReadCompressedRow(var Row: TBytes): Boolean;
    function IsSystemMissingValue(D: Double; Bits: UInt64): Boolean;
    procedure AddRowToDatabase(const Row: TBytes);
  public
    constructor Create(const AFileName: string; ADB: TSPSSDatabase);
    destructor Destroy; override;
    procedure Load;
  end;

procedure TSavReader.RequireBytes(Count: Int64; const Ctx: string);
begin
  if (Count < 0) or (FStream.Position + Count > FFileSize) then
    raise EInvalidSPSSData.Create('Unexpected end of SAV file while reading ' + Ctx);
end;

procedure TSavReader.SkipBytes(Count: Int64; const Ctx: string);
begin
  if Count <= 0 then
    Exit;
  RequireBytes(Count, Ctx);
  FStream.Position := FStream.Position + Count;
end;

procedure TSavReader.ReadExact(var Buffer; Count: Integer; const Ctx: string);
begin
  if Count <= 0 then
    Exit;
  RequireBytes(Count, Ctx);
  FStream.ReadBuffer(Buffer, Count);
end;

function TSavReader.ReadByteArray(Count: Integer; const Ctx: string): TBytes;
begin
  if Count < 0 then
    raise EInvalidSPSSData.Create('Invalid negative length while reading ' + Ctx);
  if Count = 0 then
    Exit(nil);
  RequireBytes(Count, Ctx);
  SetLength(Result, Count);
  FStream.ReadBuffer(Result[0], Count);
end;

function TSavReader.ReadI32(const Ctx: string): Int32;
begin
  ReadExact(Result, SizeOf(Result), Ctx);
end;

function TSavReader.ReadUInt64(const Ctx: string): UInt64;
begin
  ReadExact(Result, SizeOf(Result), Ctx);
end;

function TSavReader.ReadDouble(const Ctx: string): Double;
begin
  ReadExact(Result, SizeOf(Result), Ctx);
end;

function TSavReader.ReadByteVal(const Ctx: string): Byte;
begin
  ReadExact(Result, 1, Ctx);
end;

function TSavReader.BytesToText(const Data: TBytes; StartPos, Count: Integer;
  TrimLeft, TrimRight: Boolean): string;
var
  S, E, N: Integer;
  Tmp: TBytes;
begin
  S := StartPos;
  E := StartPos + Count;
  if S < 0 then
    S := 0;
  if E > Length(Data) then
    E := Length(Data);
  if E < S then
    E := S;
  if TrimLeft then
    while (S < E) and ((Data[S] = 0) or (Data[S] = 32)) do
      Inc(S);
  if TrimRight then
    while (E > S) and ((Data[E - 1] = 0) or (Data[E - 1] = 32)) do
      Dec(E);
  N := E - S;
  if N <= 0 then
    Exit('');
  SetLength(Tmp, N);
  Move(Data[S], Tmp[0], N);
  Result := FEncoding.GetString(Tmp);
end;

function TSavReader.TakeI32(const Data: TBytes; var Pos: Integer;
  const Ctx: string): Int32;
begin
  if (Pos < 0) or (Pos + 4 > Length(Data)) then
    raise EInvalidSPSSData.Create('Malformed SAV extension data (truncated ' + Ctx + ')');
  Result := LEI32(Data, Pos);
  Inc(Pos, 4);
end;

procedure TSavReader.ReadHeader;
var
  H: TBytes;
  LayoutCode: Int32;
begin
  if FFileSize < 176 then
    raise EInvalidSPSSData.Create('File is too small to be a SPSS SAV file');
  SetLength(H, 176);
  FStream.Position := 0;
  FStream.ReadBuffer(H[0], 176);
  if (H[0] <> 36) or (H[1] <> Ord('F')) or (H[2] <> Ord('L')) or (H[3] <> Ord('2')) then
    raise EInvalidSPSSData.Create('Not a valid SPSS SAV file (missing $FL2 signature)');
  LayoutCode := LEI32(H, 64);
  if LayoutCode <> 2 then
    raise EInvalidSPSSData.CreateFmt('Unsupported SAV layout code %d', [LayoutCode]);
  FHeaderCaseSize := LEI32(H, 68);
  FCompression := LEI32(H, 72);
  if (FCompression <> 0) and (FCompression <> 1) then
    raise EInvalidSPSSData.CreateFmt('Unsupported SAV compression mode %d', [FCompression]);
  FHeaderNCases := LEI32(H, 80);
  FBias := LEDouble(H, 84);
  SetLength(FFileLabelRaw, 64);
  Move(H[109], FFileLabelRaw[0], 64);
end;

procedure TSavReader.ScanEncoding;
var
  RecType, Sub, Size, Count, I, L, N, HasLabel, NMiss: Int32;
  DataLen: Int64;
  Data: TBytes;
  S: string;
begin
  FCandidateCodePage := 0;
  FSubtypeEncoding := '';
  FStream.Position := 176;
  while True do
  begin
    RecType := ReadI32('record type');
    case RecType of
      2:
        begin
          ReadI32('variable type');
          HasLabel := ReadI32('variable has-label flag');
          NMiss := ReadI32('variable missing count');
          ReadI32('variable print format');
          ReadI32('variable write format');
          ReadByteArray(8, 'variable name');
          if HasLabel <> 0 then
          begin
            L := ReadI32('variable label length');
            if L < 0 then
              raise EInvalidSPSSData.Create('Negative variable label length in SAV file');
            SkipBytes(((Int64(L) + 3) div 4) * 4, 'variable label');
          end;
          if NMiss <> 0 then
          begin
            if (NMiss < -3) or (NMiss > 3) then
              raise EInvalidSPSSData.CreateFmt('Unsupported missing value count %d in SAV file', [NMiss]);
            N := Abs(NMiss);
            SkipBytes(Int64(N) * 8, 'variable missing values');
          end;
        end;
      3:
        begin
          Count := ReadI32('value label count');
          if Count < 0 then
            raise EInvalidSPSSData.Create('Negative value label count in SAV file');
          for I := 0 to Count - 1 do
          begin
            SkipBytes(8, 'value label key');
            L := ReadByteVal('value label length');
            SkipBytes(((Int64(L) + 8) div 8) * 8 - 1, 'value label text');
          end;
        end;
      4:
        begin
          Count := ReadI32('value label index count');
          if Count < 0 then
            raise EInvalidSPSSData.Create('Negative value label index count in SAV file');
          SkipBytes(Int64(Count) * 4, 'value label variable indexes');
        end;
      6:
        begin
          Count := ReadI32('document line count');
          if Count < 0 then
            raise EInvalidSPSSData.Create('Negative document line count in SAV file');
          SkipBytes(Int64(Count) * SPSS_DOC_LINE_BYTES, 'document lines');
        end;
      7:
        begin
          Sub := ReadI32('extension subtype');
          Size := ReadI32('extension element size');
          Count := ReadI32('extension element count');
          if (Size < 0) or (Count < 0) then
            raise EInvalidSPSSData.Create('Invalid SAV extension length');
          DataLen := Int64(Size) * Count;
          if Sub = 3 then
          begin
            if (DataLen < 0) or (DataLen > MaxInt) then
              raise EInvalidSPSSData.Create('Invalid SAV integer info length');
            if DataLen >= 32 then
            begin
              Data := ReadByteArray(DataLen, 'integer info');
              FCandidateCodePage := LEI32(Data, 28);
            end
            else
              SkipBytes(DataLen, 'integer info');
          end
          else if Sub = 20 then
          begin
            if (DataLen < 0) or (DataLen > 4096) then
            begin
              SkipBytes(DataLen, 'encoding info');
            end
            else
            begin
              Data := ReadByteArray(DataLen, 'encoding info');
              S := '';
              for I := 0 to High(Data) do
                if Data[I] <> 0 then
                  S := S + Chr(Data[I]);
              FSubtypeEncoding := Trim(S);
            end;
          end
          else
            SkipBytes(DataLen, 'extension data');
        end;
      999:
        begin
          ReadI32('dictionary terminator filler');
          Break;
        end;
    else
      raise EInvalidSPSSData.CreateFmt('Unsupported SAV record type %d in dictionary', [RecType]);
    end;
  end;
end;

function TSavReader.ChooseCodePage: Integer;
var
  Up: string;
begin
  Up := Uppercase(FSubtypeEncoding);
  if (Pos('UTF-8', Up) > 0) or (Pos('UTF8', Up) > 0) then
    Exit(65001);
  if (Pos('1252', Up) > 0) then
    Exit(1252);
  if FCandidateCodePage = 0 then
    Exit(1252);
  case FCandidateCodePage of
    1, 2, 3: Result := 1252;
  else
    Result := FCandidateCodePage;
  end;
end;

procedure TSavReader.InitEncoding;
begin
  FCodePage := ChooseCodePage;
  FOwnsEncoding := False;
  FEncoding := nil;
  try
    if FCodePage = 65001 then
      FEncoding := TEncoding.UTF8
    else if FCodePage = 20127 then
      FEncoding := TEncoding.ASCII
    else
    begin
      FEncoding := TEncoding.GetEncoding(FCodePage);
      FOwnsEncoding := True;
    end;
  except
    FEncoding := TEncoding.Default;
    FOwnsEncoding := False;
  end;
  FFileLabel := BytesToText(FFileLabelRaw, 0, Length(FFileLabelRaw), False, True);
end;

procedure TSavReader.ParseVariableRecord;
var
  RecType, HasLabelInt, NMiss, N, I, L: Integer;
  PFmt, WFmt: Int32;
  Cap: Int64;
  NameBytes, LabelBytes, MissingBytes: TBytes;
  LabelText: string;
  MissingValues: TArray<Double>;
  MissingTexts: TArray<string>;
  MissingKind: TSPSSMissingKind;
  MissingFrom, MissingTo, MissingExtra: Double;
  D: Double;
  IsStringRec: Boolean;
  G: TSavGroupRec;
begin
  RecType := ReadI32('variable record type');
  HasLabelInt := ReadI32('variable has-label flag');
  NMiss := ReadI32('variable missing count');
  PFmt := ReadI32('variable print format');
  WFmt := ReadI32('variable write format');
  NameBytes := ReadByteArray(8, 'variable name');
  LabelText := '';
  if HasLabelInt <> 0 then
  begin
    L := ReadI32('variable label length');
    if L < 0 then
      raise EInvalidSPSSData.Create('Negative variable label length in SAV file');
    Cap := ((Int64(L) + 3) div 4) * 4;
    if Cap > MaxInt then
      raise EInvalidSPSSData.Create('Variable label is too large in SAV file');
    LabelBytes := ReadByteArray(Cap, 'variable label');
    LabelText := BytesToText(LabelBytes, 0, L, False, True);
  end;
  if (NMiss < -3) or (NMiss > 3) then
    raise EInvalidSPSSData.CreateFmt('Unsupported missing value count %d in SAV file', [NMiss]);
  IsStringRec := (RecType > 0) or (SavFmtCode(PFmt) = 1) or (SavFmtCode(WFmt) = 1);
  SetLength(MissingValues, 0);
  SetLength(MissingTexts, 0);
  MissingKind := mkNone;
  MissingFrom := 0;
  MissingTo := 0;
  MissingExtra := 0;
  N := Abs(NMiss);
  if N > 0 then
  begin
    if IsStringRec then
    begin
      SetLength(MissingTexts, N);
      for I := 0 to N - 1 do
      begin
        MissingBytes := ReadByteArray(8, 'string missing value');
        MissingTexts[I] := BytesToText(MissingBytes, 0, 8, False, True);
      end;
      MissingKind := mkValues;
    end
    else
    begin
      SetLength(MissingValues, N);
      for I := 0 to N - 1 do
      begin
        D := ReadDouble('numeric missing value');
        MissingValues[I] := D;
      end;
      if NMiss < 0 then
      begin
        if N >= 3 then
        begin
          MissingKind := mkRangeWithValue;
          MissingFrom := MissingValues[0];
          MissingTo := MissingValues[1];
          MissingExtra := MissingValues[2];
        end
        else if N = 2 then
        begin
          MissingKind := mkRange;
          MissingFrom := MissingValues[0];
          MissingTo := MissingValues[1];
        end
        else
          MissingKind := mkValues;
      end
      else
        MissingKind := mkValues;
    end;
  end;
  if RecType < 0 then
  begin
    if Length(FGroups) = 0 then
      raise EInvalidSPSSData.Create('SAV continuation record without a preceding variable');
    Inc(FGroups[High(FGroups)].Slots);
    Inc(FSlotCount);
    Exit;
  end;
  FillChar(G, SizeOf(G), 0);
  G.HasLabel := HasLabelInt <> 0;
  G.NMissRaw := NMiss;
  G.PrintFmt := PFmt;
  G.WriteFmt := WFmt;
  G.ShortName := BytesToText(NameBytes, 0, 8, True, True);
  G.LabelText := LabelText;
  G.StartSlot := FSlotCount;
  G.Slots := 1;
  G.IsString := IsStringRec;
  if IsStringRec then
  begin
    if RecType > 0 then
      G.BaseWidth := RecType
    else
      G.BaseWidth := SavFmtWidth(PFmt);
    if G.BaseWidth <= 0 then
      G.BaseWidth := 8;
  end;
  G.MissingKind := MissingKind;
  G.MissingValues := MissingValues;
  G.MissingTexts := MissingTexts;
  G.MissingFrom := MissingFrom;
  G.MissingTo := MissingTo;
  G.MissingExtra := MissingExtra;
  SetLength(FGroups, Length(FGroups) + 1);
  FGroups[High(FGroups)] := G;
  Inc(FSlotCount);
end;

procedure TSavReader.ParseValueLabelRecord;
var
  Count, I, L, Padded: Integer;
  B: TBytes;
  Entry: TSavRawLabelEntry;
begin
  Count := ReadI32('value label count');
  if Count < 0 then
    raise EInvalidSPSSData.Create('Negative value label count in SAV file');
  SetLength(FPendingLabels, Count);
  for I := 0 to Count - 1 do
  begin
    Entry.RawKey := ReadUInt64('value label key');
    L := ReadByteVal('value label length');
    Padded := ((L + 1 + 7) div 8) * 8 - 1;
    B := ReadByteArray(Padded, 'value label text');
    Entry.LabelText := BytesToText(B, 0, L, False, True);
    FPendingLabels[I] := Entry;
  end;
end;

procedure TSavReader.ParseValueLabelIndexRecord;
var
  Count, I, Idx: Integer;
  Block: TSavLabelBlock;
begin
  Count := ReadI32('value label index count');
  if Count < 0 then
    raise EInvalidSPSSData.Create('Negative value label index count in SAV file');
  for I := 0 to Count - 1 do
  begin
    Idx := ReadI32('value label variable index');
    if (Length(FPendingLabels) > 0) and (Idx > 0) then
    begin
      Block.StartSlot := Idx - 1;
      Block.Entries := FPendingLabels;
      SetLength(FLabels, Length(FLabels) + 1);
      FLabels[High(FLabels)] := Block;
    end;
  end;
  SetLength(FPendingLabels, 0);
end;

procedure TSavReader.ParseDocumentRecord;
var
  Count, I: Integer;
  B: TBytes;
begin
  Count := ReadI32('document line count');
  if Count < 0 then
    raise EInvalidSPSSData.Create('Negative document line count in SAV file');
  for I := 0 to Count - 1 do
  begin
    B := ReadByteArray(SPSS_DOC_LINE_BYTES, 'document line');
    FDB.FNotes.Add(BytesToText(B, 0, SPSS_DOC_LINE_BYTES, False, True));
  end;
end;

procedure TSavReader.ParseLongNamesPayload(const Data: TBytes);
var
  S, Token: string;
  StartPos, SepPos, EqPos: Integer;
  Key, Val: string;
begin
  S := BytesToText(Data, 0, Length(Data), False, True);
  StartPos := 1;
  while StartPos <= Length(S) do
  begin
    SepPos := StartPos;
    while (SepPos <= Length(S)) and (S[SepPos] <> #9) do
      Inc(SepPos);
    Token := Trim(Copy(S, StartPos, SepPos - StartPos));
    EqPos := Pos('=', Token);
    if EqPos > 0 then
    begin
      Key := Trim(Copy(Token, 1, EqPos - 1));
      Val := Trim(Copy(Token, EqPos + 1, MaxInt));
      if (Key <> '') and (Val <> '') then
        FLongNames.AddOrSetValue(Uppercase(Key), Val);
    end;
    StartPos := SepPos + 1;
  end;
end;

procedure TSavReader.ParseVlsWidthsPayload(const Data: TBytes);
var
  S, Token, ValPart: string;
  StartPos, SepPos, EqPos: Integer;
  Key: string;
  I, W: Integer;
  C: Char;
begin
  S := BytesToText(Data, 0, Length(Data), False, True);
  StartPos := 1;
  while StartPos <= Length(S) do
  begin
    SepPos := StartPos;
    while (SepPos <= Length(S)) and (S[SepPos] <> #9) do
      Inc(SepPos);
    Token := Trim(Copy(S, StartPos, SepPos - StartPos));
    EqPos := Pos('=', Token);
    if EqPos > 0 then
    begin
      Key := Trim(Copy(Token, 1, EqPos - 1));
      ValPart := Trim(Copy(Token, EqPos + 1, MaxInt));
      W := 0;
      for I := 1 to Length(ValPart) do
      begin
        C := ValPart[I];
        if (C >= '0') and (C <= '9') then
        begin
          if W <= (MaxInt - (Ord(C) - Ord('0'))) div 10 then
            W := W * 10 + (Ord(C) - Ord('0'))
          else
            W := MaxInt;
        end
        else
          Break;
      end;
      if (Key <> '') and (W > 0) then
        FVlsWidths.AddOrSetValue(Uppercase(Key), W);
    end;
    StartPos := SepPos + 1;
  end;
end;

procedure TSavReader.ParseLongLabelsPayload(const Data: TBytes);
var
  Pos, NameLen, Width, Count, I, ValueLen, LabelLen: Integer;
  Block: TSavLongLabelBlock;
begin
  Pos := 0;
  while Pos < Length(Data) do
  begin
    NameLen := TakeI32(Data, Pos, 'long value label name length');
    if (NameLen < 0) or (Pos + NameLen > Length(Data)) then
      raise EInvalidSPSSData.Create('Malformed long value label name in SAV file');
    Block.Name := BytesToText(Data, Pos, NameLen, True, True);
    Inc(Pos, NameLen);
    Width := TakeI32(Data, Pos, 'long value label width');
    Block.Width := Width;
    Count := TakeI32(Data, Pos, 'long value label count');
    if (Count < 0) or (Count > 1000000) then
      raise EInvalidSPSSData.Create('Invalid long value label count in SAV file');
    SetLength(Block.Entries, Count);
    for I := 0 to Count - 1 do
    begin
      ValueLen := TakeI32(Data, Pos, 'long value label value length');
      if (ValueLen < 0) or (Pos + ValueLen > Length(Data)) then
        raise EInvalidSPSSData.Create('Malformed long value label value in SAV file');
      Block.Entries[I].KeyText := BytesToText(Data, Pos, ValueLen, False, True);
      Inc(Pos, ValueLen);
      LabelLen := TakeI32(Data, Pos, 'long value label text length');
      if (LabelLen < 0) or (Pos + LabelLen > Length(Data)) then
        raise EInvalidSPSSData.Create('Malformed long value label text in SAV file');
      Block.Entries[I].LabelText := BytesToText(Data, Pos, LabelLen, False, True);
      Inc(Pos, LabelLen);
    end;
    SetLength(FLongLabels, Length(FLongLabels) + 1);
    FLongLabels[High(FLongLabels)] := Block;
  end;
end;

procedure TSavReader.ParseLongMissingPayload(const Data: TBytes);
var
  Pos, NameLen, Count, ValueLen, I: Integer;
  Block: TSavLongMissingBlock;
begin
  Pos := 0;
  while Pos < Length(Data) do
  begin
    NameLen := TakeI32(Data, Pos, 'long string missing name length');
    if (NameLen < 0) or (Pos + NameLen > Length(Data)) then
      raise EInvalidSPSSData.Create('Malformed long string missing name in SAV file');
    Block.Name := BytesToText(Data, Pos, NameLen, True, True);
    Inc(Pos, NameLen);
    if Pos >= Length(Data) then
      raise EInvalidSPSSData.Create('Malformed long string missing record in SAV file');
    Count := Data[Pos];
    Inc(Pos);
    if (Count < 1) or (Count > 3) then
      raise EInvalidSPSSData.Create('Invalid long string missing value count in SAV file');
    ValueLen := TakeI32(Data, Pos, 'long string missing value length');
    if (ValueLen < 0) or (ValueLen > 1000000) then
      raise EInvalidSPSSData.Create('Invalid long string missing value length in SAV file');
    SetLength(Block.Texts, Count);
    for I := 0 to Count - 1 do
    begin
      if Pos + ValueLen > Length(Data) then
        raise EInvalidSPSSData.Create('Malformed long string missing value in SAV file');
      Block.Texts[I] := BytesToText(Data, Pos, ValueLen, False, True);
      Inc(Pos, ValueLen);
    end;
    SetLength(FLongMissing, Length(FLongMissing) + 1);
    FLongMissing[High(FLongMissing)] := Block;
  end;
end;

procedure TSavReader.ParseExtendedFormatsPayload(const Data: TBytes);
var
  Pos, NameLen: Integer;
  Entry: TSavExtFmtEntry;
begin
  Pos := 0;
  while Pos < Length(Data) do
  begin
    NameLen := TakeI32(Data, Pos, 'extended format name length');
    if (NameLen < 0) or (Pos + NameLen > Length(Data)) then
      raise EInvalidSPSSData.Create('Malformed extended format name in SAV file');
    Entry.Name := BytesToText(Data, Pos, NameLen, True, True);
    Inc(Pos, NameLen);
    Entry.PrintFmt := TakeI32(Data, Pos, 'extended print format');
    Entry.WriteFmt := TakeI32(Data, Pos, 'extended write format');
    SetLength(FExtFmts, Length(FExtFmts) + 1);
    FExtFmts[High(FExtFmts)] := Entry;
  end;
end;

procedure TSavReader.ParseExtensionRecord;
var
  Sub, Size, Count, I: Integer;
  DataLen: Int64;
  Data: TBytes;
  Q2: Int64;
  Bits0, Bits1, Bits2: UInt64;
begin
  Sub := ReadI32('extension subtype');
  Size := ReadI32('extension element size');
  Count := ReadI32('extension element count');
  if (Size < 0) or (Count < 0) then
    raise EInvalidSPSSData.Create('Invalid SAV extension length');
  DataLen := Int64(Size) * Count;
  if DataLen < 0 then
    raise EInvalidSPSSData.Create('Invalid SAV extension length');
  case Sub of
    4:
      begin
        if (Size = 8) and (Count = 3) and (DataLen = 24) then
        begin
          Data := ReadByteArray(24, 'floating point info');
          Move(Data[0], Bits0, 8);
          Move(Data[8], Bits1, 8);
          Move(Data[16], Bits2, 8);
          FSysmisBits := Bits0;
        end
        else
          SkipBytes(DataLen, 'floating point info');
      end;
    11:
      begin
        if (Size = 4) and (DataLen <= MaxInt) then
        begin
          Data := ReadByteArray(Int32(DataLen), 'variable display values');
          SetLength(FDisplayValues, Count);
          for I := 0 to Count - 1 do
            FDisplayValues[I] := LEI32(Data, I * 4);
        end
        else
          SkipBytes(DataLen, 'variable display values');
      end;
    13:
      begin
        if DataLen > MaxInt then
          raise EInvalidSPSSData.Create('Long variable names record is too large');
        Data := ReadByteArray(Int32(DataLen), 'long variable names');
        ParseLongNamesPayload(Data);
      end;
    14:
      begin
        if DataLen > MaxInt then
          raise EInvalidSPSSData.Create('Very long string record is too large');
        Data := ReadByteArray(Int32(DataLen), 'very long string widths');
        ParseVlsWidthsPayload(Data);
      end;
    16:
      begin
        if DataLen >= 16 then
        begin
          Data := ReadByteArray(Int32(Min(DataLen, Int64(MaxInt))), 'number of cases');
          Q2 := LEI64(Data, 8);
          if Q2 >= 0 then
            FExtNCases := Q2;
        end
        else
          SkipBytes(DataLen, 'number of cases');
      end;
    20:
      SkipBytes(DataLen, 'encoding record');
    21:
      begin
        if DataLen > MaxInt then
          raise EInvalidSPSSData.Create('Long string value labels record is too large');
        Data := ReadByteArray(Int32(DataLen), 'long string value labels');
        ParseLongLabelsPayload(Data);
      end;
    22:
      begin
        if DataLen > MaxInt then
          raise EInvalidSPSSData.Create('Long string missing values record is too large');
        Data := ReadByteArray(Int32(DataLen), 'long string missing values');
        ParseLongMissingPayload(Data);
      end;
    25:
      begin
        if DataLen > MaxInt then
          raise EInvalidSPSSData.Create('Extended formats record is too large');
        Data := ReadByteArray(Int32(DataLen), 'extended formats');
        ParseExtendedFormatsPayload(Data);
      end;
  else
    SkipBytes(DataLen, 'extension data');
  end;
end;

procedure TSavReader.ParseDictionary;
var
  RecType: Integer;
begin
  FStream.Position := 176;
  SetLength(FGroups, 0);
  SetLength(FLabels, 0);
  SetLength(FPendingLabels, 0);
  SetLength(FLongLabels, 0);
  SetLength(FLongMissing, 0);
  SetLength(FExtFmts, 0);
  SetLength(FDisplayValues, 0);
  FSlotCount := 0;
  while True do
  begin
    RecType := ReadI32('dictionary record type');
    case RecType of
      2: ParseVariableRecord;
      3: ParseValueLabelRecord;
      4: ParseValueLabelIndexRecord;
      6: ParseDocumentRecord;
      7: ParseExtensionRecord;
      999:
        begin
          ReadI32('dictionary terminator filler');
          FDataStart := FStream.Position;
          Break;
        end;
    else
      raise EInvalidSPSSData.CreateFmt('Unsupported SAV record type %d in dictionary', [RecType]);
    end;
  end;
end;

function TSavReader.FindExtFormat(const AName: string; out AFmt: Int32): Boolean;
var
  I: Integer;
begin
  AFmt := 0;
  for I := 0 to High(FExtFmts) do
    if SameText(FExtFmts[I].Name, AName) then
    begin
      AFmt := FExtFmts[I].PrintFmt;
      Exit(True);
    end;
  Result := False;
end;

procedure TSavReader.ResolveCaseCount;
begin
  if FHeaderNCases >= 0 then
    FResolvedNCases := FHeaderNCases
  else if FExtNCases >= 0 then
    FResolvedNCases := FExtNCases
  else
    FResolvedNCases := -1;
end;

procedure TSavReader.AddLoadedLabel(V: TSPSSVariable; IsString: Boolean;
  const LabelText: string; RawKey: UInt64);
var
  B: TBytes;
  Text: string;
  D: Double;
begin
  if LabelText = '' then
    Exit;
  if IsString then
  begin
    SetLength(B, 8);
    Move(RawKey, B[0], 8);
    Text := BytesToText(B, 0, 8, False, True);
    if Text = '' then
      Exit;
    if Utf8ByteLength(Text) > V.Width then
      Exit;
    V.AddValueLabel(Text, LabelText);
  end
  else
  begin
    Move(RawKey, D, 8);
    if not IsFiniteNumber(D) then
      Exit;
    V.AddValueLabel(D, LabelText);
  end;
end;

procedure TSavReader.AddLoadedTextLabel(V: TSPSSVariable; IsString: Boolean;
  const KeyText, LabelText: string);
begin
  if (KeyText = '') or (LabelText = '') then
    Exit;
  if IsString then
  begin
    if Utf8ByteLength(KeyText) > V.Width then
      Exit;
    V.AddValueLabel(KeyText, LabelText);
  end
  else
    V.AddValueLabel(KeyText, LabelText);
end;

procedure TSavReader.BuildVariables;
var
  I, J, K, Segs, VlsW, Off, Stride, DW, MCode, ACode: Integer;
  G: TSavGroupRec;
  Plan: TSavVarPlan;
  Key, Short, LongName, Name: string;
  FmtCode, W, D, ExtFmt, ExtCode, ExtW: Integer;
  V: TSPSSVariable;
begin
  SetLength(FPlans, 0);
  I := 0;
  while I < Length(FGroups) do
  begin
    G := FGroups[I];
    Short := Trim(G.ShortName);
    Key := Uppercase(Short);
    VlsW := 0;
    if G.IsString and FVlsWidths.TryGetValue(Key, VlsW) and (VlsW > 255) then
      Segs := (VlsW + 251) div 252
    else
      Segs := 1;
    if Segs < 1 then
      Segs := 1;
    if I + Segs > Length(FGroups) then
      raise EInvalidSPSSData.CreateFmt('Very long string variable %s is truncated in SAV dictionary', [Short]);
    FillChar(Plan, SizeOf(Plan), 0);
    Plan.GroupIndex := I;
    Plan.Segments := Segs;
    Plan.ShortName := Short;
    if (not FLongNames.TryGetValue(Key, LongName)) or (LongName = '') then
      LongName := Short;
    Plan.Name := LongName;
    Plan.IsString := G.IsString;
    if Plan.IsString then
    begin
      Plan.Format := ftString;
      Plan.Decimals := 0;
      if VlsW > 255 then
        Plan.Width := VlsW
      else
      begin
        Plan.Width := G.BaseWidth;
        if Plan.Width <= 0 then
          Plan.Width := Min(G.Slots * 8, 255);
        if Plan.Width <= 0 then
          Plan.Width := 8;
      end;
    end
    else
    begin
      FmtCode := SavFmtCode(G.PrintFmt);
      W := SavFmtWidth(G.PrintFmt);
      D := SavFmtDecimals(G.PrintFmt);
      Plan.Format := SavFormatFromCode(FmtCode);
      Plan.Width := W;
      Plan.Decimals := D;
      if FindExtFormat(Plan.Name, ExtFmt) or FindExtFormat(Short, ExtFmt) then
      begin
        ExtCode := SavFmtCode(ExtFmt);
        if (ExtCode = 85) or (ExtCode = 86) then
        begin
          if ExtCode = 85 then
            Plan.Format := ftMTime
          else
            Plan.Format := ftYmdHms;
          ExtW := SavFmtWidth(ExtFmt);
          if ExtW > 0 then
            Plan.Width := ExtW;
          Plan.Decimals := 0;
        end;
      end;
      if Plan.Width <= 0 then
      begin
        GetFormatDefaults(Plan.Format, W, D);
        Plan.Width := W;
        if Plan.Decimals < 0 then
          Plan.Decimals := D;
      end;
      if Plan.Decimals < 0 then
        Plan.Decimals := 0;
      if IsDateFormat(Plan.Format) then
        Plan.Decimals := 0;
    end;
    SetLength(FPlans, Length(FPlans) + 1);
    FPlans[High(FPlans)] := Plan;
    Inc(I, Segs);
  end;
  if Length(FPlans) = 0 then
    raise EInvalidSPSSData.Create('SAV file contains no variables');
  Stride := 0;
  if Length(FDisplayValues) = Length(FGroups) * 3 then
    Stride := 3
  else if Length(FDisplayValues) = Length(FGroups) * 2 then
    Stride := 2;
  for I := 0 to High(FPlans) do
  begin
    Plan := FPlans[I];
    G := FGroups[Plan.GroupIndex];
    try
      if Plan.IsString then
        V := FDB.AddString(Plan.Name, Plan.Width, G.LabelText)
      else
        V := FDB.AddNumeric(Plan.Name, Plan.Format, Plan.Width, Plan.Decimals, G.LabelText);
    except
      on E: Exception do
        raise EInvalidSPSSData.CreateFmt('Invalid variable "%s" in SAV file: %s', [Plan.Name, E.Message]);
    end;
    Plan.Variable := V;
    FPlans[I].Variable := V;
    if Stride > 0 then
    begin
      Off := Plan.GroupIndex * Stride;
      MCode := FDisplayValues[Off];
      case MCode of
        1: V.Measure := smNominal;
        2: V.Measure := smOrdinal;
        3: V.Measure := smScale;
      end;
      if Stride = 3 then
      begin
        DW := FDisplayValues[Off + 1];
        ACode := FDisplayValues[Off + 2];
        if DW > 0 then
          V.DisplayWidth := DW;
      end
      else
        ACode := FDisplayValues[Off + 1];
      case ACode of
        0: V.Alignment := saLeft;
        1: V.Alignment := saRight;
        2: V.Alignment := saCenter;
      end;
    end;
    if G.MissingKind = mkValues then
    begin
      if Plan.IsString then
      begin
        if Length(G.MissingTexts) > 0 then
          V.SetMissingValues(G.MissingTexts);
      end
      else if Length(G.MissingValues) > 0 then
        V.SetMissingValues(G.MissingValues);
    end
    else if (not Plan.IsString) and (G.MissingKind = mkRange) then
      V.SetMissingRange(G.MissingFrom, G.MissingTo)
    else if (not Plan.IsString) and (G.MissingKind = mkRangeWithValue) then
      V.SetMissingRangeWithValue(G.MissingFrom, G.MissingTo, G.MissingExtra);
    for J := 0 to High(FLongMissing) do
    begin
      Name := FLongMissing[J].Name;
      if SameText(Name, Plan.Name) or SameText(Name, Plan.ShortName) then
      begin
        if Plan.IsString and (Length(FLongMissing[J].Texts) > 0) then
          V.SetMissingValues(FLongMissing[J].Texts);
      end;
    end;
    for J := 0 to High(FLabels) do
      if FLabels[J].StartSlot = G.StartSlot then
        for K := 0 to High(FLabels[J].Entries) do
          AddLoadedLabel(V, Plan.IsString, FLabels[J].Entries[K].LabelText,
            FLabels[J].Entries[K].RawKey);
    for J := 0 to High(FLongLabels) do
    begin
      Name := FLongLabels[J].Name;
      if SameText(Name, Plan.Name) or SameText(Name, Plan.ShortName) then
        for K := 0 to High(FLongLabels[J].Entries) do
          AddLoadedTextLabel(V, Plan.IsString,
            FLongLabels[J].Entries[K].KeyText,
            FLongLabels[J].Entries[K].LabelText);
    end;
  end;
end;

function TSavReader.IsSystemMissingValue(D: Double; Bits: UInt64): Boolean;
begin
  Result := (Bits = SAV_SYSMIS_BITS) or (Bits = SAV_HIGHEST_BITS) or
    (Bits = SAV_LOWEST_BITS) or (Bits = FSysmisBits) or (D <> D);
end;

procedure TSavReader.AddRowToDatabase(const Row: TBytes);
var
  Values: TSPSSValueArray;
  I, Seg, Off, Take, N, SegBytes: Integer;
  G: TSavGroupRec;
  D: Double;
  Bits: UInt64;
  Raw: TBytes;
  Text: string;
  Plan: TSavVarPlan;
begin
  SetLength(Values, Length(FPlans));
  for I := 0 to High(FPlans) do
  begin
    Plan := FPlans[I];
    G := FGroups[Plan.GroupIndex];
    Off := G.StartSlot * 8;
    if not Plan.IsString then
    begin
      if Off + 8 > Length(Row) then
        raise EInvalidSPSSData.Create('SAV data row is too short');
      Move(Row[Off], Bits, 8);
      Move(Row[Off], D, 8);
      if IsSystemMissingValue(D, Bits) then
        Values[I] := SPSSMiss
      else
        Values[I] := SPSSNum(D);
    end
    else
    begin
      SetLength(Raw, 0);
      if Plan.Segments <= 1 then
      begin
        N := Plan.Width;
        SegBytes := G.Slots * 8;
        if N > SegBytes then
          N := SegBytes;
        if N > 0 then
        begin
          if Off + N > Length(Row) then
            raise EInvalidSPSSData.Create('SAV data row is too short');
          SetLength(Raw, N);
          Move(Row[Off], Raw[0], N);
        end;
      end
      else
      begin
        for Seg := 0 to Plan.Segments - 1 do
        begin
          G := FGroups[Plan.GroupIndex + Seg];
          Off := G.StartSlot * 8;
          SegBytes := G.Slots * 8;
          if Off + SegBytes > Length(Row) then
            raise EInvalidSPSSData.Create('SAV data row is too short');
          if Seg < Plan.Segments - 1 then
          begin
            Take := SegBytes;
            if Take > 255 then
              Take := 255;
          end
          else
            Take := SegBytes;
          if Take > 0 then
          begin
            N := Length(Raw);
            SetLength(Raw, N + Take);
            Move(Row[Off], Raw[N], Take);
          end;
        end;
      end;
      N := Length(Raw);
      while (N > 0) and ((Raw[N - 1] = 0) or (Raw[N - 1] = 32)) do
        Dec(N);
      if N > Plan.Width then
        N := Plan.Width;
      Text := BytesToText(Raw, 0, N, False, False);
      Values[I] := SPSSStr(Text);
    end;
  end;
  FDB.AddCase(Values);
end;

procedure TSavReader.ReadUncompressedCases;
var
  Row: TBytes;
  RowLen: Integer;
  Count: Int64;
  Got: Integer;
begin
  RowLen := FSlotCount * 8;
  if RowLen <= 0 then
    Exit;
  SetLength(Row, RowLen);
  FStream.Position := FDataStart;
  Count := 0;
  while (FResolvedNCases < 0) or (Count < FResolvedNCases) do
  begin
    Got := FStream.Read(Row[0], RowLen);
    if Got = 0 then
    begin
      if FResolvedNCases < 0 then
        Break;
      raise EInvalidSPSSData.Create('Unexpected end of uncompressed SAV data');
    end;
    if Got <> RowLen then
      raise EInvalidSPSSData.Create('Truncated uncompressed SAV data row');
    AddRowToDatabase(Row);
    Inc(Count);
  end;
end;

function TSavReader.NextCompressedSlot: Boolean;
var
  C: Byte;
  Got: Integer;
  D: Double;
  Bits: UInt64;
begin
  while True do
  begin
    if not FHasCtrlBlock then
    begin
      Got := FStream.Read(FCtrlBlock[0], 8);
      if Got = 0 then
        Exit(False);
      if Got <> 8 then
        raise EInvalidSPSSData.Create('Truncated compressed SAV control block');
      FHasCtrlBlock := True;
      FCtrlPos := 0;
    end;
    if FCtrlPos >= 8 then
    begin
      FHasCtrlBlock := False;
      Continue;
    end;
    C := FCtrlBlock[FCtrlPos];
    Inc(FCtrlPos);
    if FCtrlPos >= 8 then
      FHasCtrlBlock := False;
    case C of
      0: Continue;
      252: Exit(False);
      253:
        begin
          Got := FStream.Read(FSlotBuf[0], 8);
          if Got <> 8 then
            raise EInvalidSPSSData.Create('Truncated compressed SAV value');
          Exit(True);
        end;
      254:
        begin
          FillChar(FSlotBuf[0], 8, Ord(' '));
          Exit(True);
        end;
      255:
        begin
          Bits := FSysmisBits;
          Move(Bits, FSlotBuf[0], 8);
          Exit(True);
        end;
    else
      begin
        D := C - FBias;
        Move(D, FSlotBuf[0], 8);
        Exit(True);
      end;
    end;
  end;
end;

function TSavReader.ReadCompressedRow(var Row: TBytes): Boolean;
var
  RowOut: Integer;
begin
  RowOut := 0;
  while RowOut < Length(Row) do
  begin
    if not NextCompressedSlot then
    begin
      if RowOut = 0 then
        Exit(False);
      raise EInvalidSPSSData.Create('Truncated compressed SAV data row');
    end;
    Move(FSlotBuf[0], Row[RowOut], 8);
    Inc(RowOut, 8);
  end;
  Result := True;
end;

procedure TSavReader.ReadCompressedCases;
var
  Row: TBytes;
  RowLen: Integer;
  Count: Int64;
begin
  RowLen := FSlotCount * 8;
  if RowLen <= 0 then
    Exit;
  SetLength(Row, RowLen);
  SetLength(FSlotBuf, 8);
  FStream.Position := FDataStart;
  FHasCtrlBlock := False;
  FCtrlPos := 0;
  Count := 0;
  while (FResolvedNCases < 0) or (Count < FResolvedNCases) do
  begin
    if not ReadCompressedRow(Row) then
    begin
      if FResolvedNCases < 0 then
        Break;
      raise EInvalidSPSSData.Create('Unexpected end of compressed SAV data');
    end;
    AddRowToDatabase(Row);
    Inc(Count);
  end;
end;

procedure TSavReader.ReadData;
begin
  if FCompression = 0 then
    ReadUncompressedCases
  else
    ReadCompressedCases;
end;

constructor TSavReader.Create(const AFileName: string; ADB: TSPSSDatabase);
begin
  inherited Create;
  FDB := ADB;
  FStream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  FFileSize := FStream.Size;
  FBias := 100.0;
  FSysmisBits := SAV_SYSMIS_BITS;
  FCandidateCodePage := 0;
  FSubtypeEncoding := '';
  FCodePage := 1252;
  FEncoding := nil;
  FOwnsEncoding := False;
  FExtNCases := -1;
  FResolvedNCases := -1;
  FLongNames := TDictionary<string, string>.Create;
  FVlsWidths := TDictionary<string, Integer>.Create;
end;

destructor TSavReader.Destroy;
begin
  FLongNames.Free;
  FVlsWidths.Free;
  if FOwnsEncoding and (FEncoding <> nil) then
    FEncoding.Free;
  FStream.Free;
  inherited Destroy;
end;

procedure TSavReader.Load;
begin
  ReadHeader;
  ScanEncoding;
  InitEncoding;
  ParseDictionary;
  ResolveCaseCount;
  FDB.FileLabel := FFileLabel;
  BuildVariables;
  ReadData;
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

function TSPSSDatabase.CreateVariable(const AName: string;
  AFormat: TSPSSFormatType; AWidth, ADecimals: Integer;
  const ALabelText: string): TSPSSVariable;
var
  DefW, DefD: Integer;
begin
  ValidateVariableName(AName);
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
end;

function TSPSSDatabase.InsertVariable(Index: Integer; const AName: string;
  AFormat: TSPSSFormatType; AWidth, ADecimals: Integer;
  const ALabelText: string): TSPSSVariable;
var
  I: Integer;
  CaseVals: TSPSSValueArray;
  DefaultValue: TSPSSValue;
begin
  if (Index < 0) or (Index > FVariables.Count) then
    raise EInvalidSPSSData.CreateFmt('Variable index out of range: %d', [Index]);
  ValidateVariableName(AName);
  for I := 0 to FVariables.Count - 1 do
    if SameText(FVariables[I].Name, AName) then
      raise EInvalidSPSSData.CreateFmt('Variable "%s" is already defined', [AName]);
  Result := CreateVariable(AName, AFormat, AWidth, ADecimals, ALabelText);
  if Result.IsString then
    DefaultValue := SPSSStr('')
  else
    DefaultValue := SPSSMiss;
  for I := 0 to FCases.Count - 1 do
  begin
    CaseVals := FCases[I];
    Insert(DefaultValue, CaseVals, Index);
    FCases[I] := CaseVals;
  end;
  FVariables.Insert(Index, Result);
end;

function TSPSSDatabase.AddVariable(const AName: string; AFormat: TSPSSFormatType;
  AWidth: Integer; ADecimals: Integer; const ALabelText: string): TSPSSVariable;
begin
  Result := InsertVariable(FVariables.Count, AName, AFormat, AWidth, ADecimals, ALabelText);
end;

function TSPSSDatabase.AddNumeric(const AName: string; AFormat: TSPSSFormatType;
  AWidth: Integer; ADecimals: Integer; const ALabelText: string): TSPSSVariable;
begin
  if AFormat = ftString then
    raise EInvalidSPSSData.Create('AddNumeric cannot be used with ftString; use AddString');
  Result := AddVariable(AName, AFormat, AWidth, ADecimals, ALabelText);
end;

function TSPSSDatabase.InsertNumeric(Index: Integer; const AName: string;
  AFormat: TSPSSFormatType; AWidth: Integer; ADecimals: Integer;
  const ALabelText: string): TSPSSVariable;
begin
  if AFormat = ftString then
    raise EInvalidSPSSData.Create('InsertNumeric cannot be used with ftString; use InsertString');
  Result := InsertVariable(Index, AName, AFormat, AWidth, ADecimals, ALabelText);
end;

function TSPSSDatabase.AddString(const AName: string; AWidth: Integer;
  const ALabelText: string): TSPSSVariable;
begin
  Result := AddVariable(AName, ftString, AWidth, 0, ALabelText);
end;

function TSPSSDatabase.InsertString(Index: Integer; const AName: string;
  AWidth: Integer; const ALabelText: string): TSPSSVariable;
begin
  Result := InsertVariable(Index, AName, ftString, AWidth, 0, ALabelText);
end;

procedure TSPSSDatabase.RenameVariable(Index: Integer; const ANewName: string);
var
  I: Integer;
begin
  if (Index < 0) or (Index >= FVariables.Count) then
    raise EInvalidSPSSData.CreateFmt('Variable index out of range: %d', [Index]);
  ValidateVariableName(ANewName);
  for I := 0 to FVariables.Count - 1 do
    if (I <> Index) and SameText(FVariables[I].Name, ANewName) then
      raise EInvalidSPSSData.CreateFmt('Variable "%s" is already defined', [ANewName]);
  FVariables[Index].FName := ANewName;
end;

procedure TSPSSDatabase.SetVariableFormat(Index: Integer;
  AFormat: TSPSSFormatType; AWidth: Integer; ADecimals: Integer);
var
  V: TSPSSVariable;
  CaseVals: TSPSSValueArray;
  I, NewWidth, NewDecimals, DefW, DefD: Integer;
  VL: TSPSSValueLabel;
begin
  if (Index < 0) or (Index >= FVariables.Count) then
    raise EInvalidSPSSData.CreateFmt('Variable index out of range: %d', [Index]);
  V := FVariables[Index];
  if V.IsString then
  begin
    if AFormat <> ftString then
      raise EInvalidSPSSData.CreateFmt(
        'Cannot change string variable %s to another type with SetVariableFormat; use DeleteVariable and InsertVariable',
        [V.Name]);
    NewWidth := AWidth;
    if (NewWidth < 1) or (NewWidth > SPSS_MAX_STRING_WIDTH) then
      raise EInvalidSPSSData.CreateFmt('String width must be between 1 and %d', [SPSS_MAX_STRING_WIDTH]);
    for I := 0 to High(V.FMissingTexts) do
      if Utf8ByteLength(V.FMissingTexts[I]) > Min(NewWidth, 8) then
        raise EInvalidSPSSData.CreateFmt('Missing value for string variable %s cannot exceed %d bytes',
          [V.Name, Min(NewWidth, 8)]);
    for I := 0 to High(V.FValueLabels) do
    begin
      VL := V.FValueLabels[I];
      if VL.Value.IsText and (Utf8ByteLength(VL.Value.Text) > NewWidth) then
        raise EInvalidSPSSData.CreateFmt('Value label key "%s" exceeds width of variable %s',
          [VL.Value.Text, V.Name]);
    end;
    if NewWidth < V.Width then
      for I := 0 to FCases.Count - 1 do
      begin
        CaseVals := FCases[I];
        if (not CaseVals[Index].IsMissing) and CaseVals[Index].IsText then
          CaseVals[Index].Text := Utf8TruncateText(CaseVals[Index].Text, NewWidth);
        FCases[I] := CaseVals;
      end;
    V.FFormat := ftString;
    V.FWidth := NewWidth;
    V.FDecimals := 0;
  end
  else
  begin
    if (AFormat = ftString) or (AFormat = ftAuto) then
      raise EInvalidSPSSData.CreateFmt(
        'Cannot change numeric variable %s to another type with SetVariableFormat; use DeleteVariable and InsertVariable',
        [V.Name]);
    GetFormatDefaults(AFormat, DefW, DefD);
    NewWidth := AWidth;
    if NewWidth <= 0 then
      NewWidth := DefW;
    NewDecimals := ADecimals;
    if NewDecimals < 0 then
      NewDecimals := DefD;
    if IsDateFormat(AFormat) then
      NewDecimals := 0;
    if (NewWidth < 1) or (NewWidth > 255) then
      raise EInvalidSPSSData.Create('Numeric format width must be between 1 and 255');
    if (NewDecimals < 0) or (NewDecimals > 255) then
      raise EInvalidSPSSData.Create('Numeric format decimals must be between 0 and 255');
    V.FFormat := AFormat;
    V.FWidth := NewWidth;
    V.FDecimals := NewDecimals;
  end;
end;

procedure TSPSSDatabase.DeleteVariable(Index: Integer);
var
  C: Integer;
  CaseVals: TSPSSValueArray;
begin
  if (Index < 0) or (Index >= FVariables.Count) then
    raise EInvalidSPSSData.CreateFmt('Variable index out of range: %d', [Index]);
  for C := 0 to FCases.Count - 1 do
  begin
    CaseVals := FCases[C];
    Delete(CaseVals, Index, 1);
    FCases[C] := CaseVals;
  end;
  FVariables.Delete(Index);
end;

procedure TSPSSDatabase.MoveVariable(FromIndex, ToIndex: Integer);
var
  V: TSPSSVariable;
  C: Integer;
  CaseVals: TSPSSValueArray;
  Val: TSPSSValue;
begin
  if (FromIndex < 0) or (FromIndex >= FVariables.Count) then
    raise EInvalidSPSSData.CreateFmt('Variable index out of range: %d', [FromIndex]);
  if (ToIndex < 0) or (ToIndex >= FVariables.Count) then
    raise EInvalidSPSSData.CreateFmt('Variable index out of range: %d', [ToIndex]);
  if FromIndex = ToIndex then
    Exit;
  V := FVariables[FromIndex];
  FVariables.Extract(V);
  FVariables.Insert(ToIndex, V);
  for C := 0 to FCases.Count - 1 do
  begin
    CaseVals := FCases[C];
    Val := CaseVals[FromIndex];
    Delete(CaseVals, FromIndex, 1);
    Insert(Val, CaseVals, ToIndex);
    FCases[C] := CaseVals;
  end;
end;

procedure TSPSSDatabase.ValidateCaseValues(const AValues: array of TSPSSValue);
var
  I: Integer;
  V: TSPSSVariable;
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
end;

function TSPSSDatabase.AddCase(const AValues: array of TSPSSValue): Integer;
var
  I: Integer;
  Values: TSPSSValueArray;
begin
  ValidateCaseValues(AValues);
  SetLength(Values, Length(AValues));
  for I := 0 to High(AValues) do
    Values[I] := AValues[I];
  FCases.Add(Values);
  Result := FCases.Count - 1;
end;

procedure TSPSSDatabase.SetCase(Index: Integer; const AValues: array of TSPSSValue);
var
  I: Integer;
  Values: TSPSSValueArray;
begin
  if (Index < 0) or (Index >= FCases.Count) then
    raise EInvalidSPSSData.CreateFmt('Case index out of range: %d', [Index]);
  ValidateCaseValues(AValues);
  SetLength(Values, Length(AValues));
  for I := 0 to High(AValues) do
    Values[I] := AValues[I];
  FCases[Index] := Values;
end;

procedure TSPSSDatabase.DeleteCase(Index: Integer);
begin
  if (Index < 0) or (Index >= FCases.Count) then
    raise EInvalidSPSSData.CreateFmt('Case index out of range: %d', [Index]);
  FCases.Delete(Index);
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

procedure TSPSSDatabase.LoadFromSav(const AFileName: string);
var
  Temp: TSPSSDatabase;
  Reader: TSavReader;
  I: Integer;
begin
  if Trim(AFileName) = '' then
    raise EInvalidSPSSData.Create('SAV file name cannot be empty');
  if not FileExists(AFileName) then
    raise EInvalidSPSSData.CreateFmt('SAV file not found: %s', [AFileName]);
  Temp := TSPSSDatabase.Create;
  Reader := nil;
  try
    Reader := TSavReader.Create(AFileName, Temp);
    Reader.Load;
    FreeAndNil(Reader);
    Clear;
    while Temp.FVariables.Count > 0 do
      FVariables.Add(Temp.FVariables.Extract(Temp.FVariables[0]));
    for I := 0 to Temp.FCases.Count - 1 do
      FCases.Add(Temp.FCases[I]);
    Temp.FCases.Clear;
    FNotes.Assign(Temp.FNotes);
    FFileLabel := Temp.FFileLabel;
  finally
    Reader.Free;
    Temp.Free;
  end;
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
