# SPSSDatabase.pas

Unidad Delphi 13 Florence para construir y exportar bases de datos SPSS sin dependencias externas de ejecución. Genera:

- `.sav` sin compresión, en UTF-8.
- `.raw` de ancho fijo en UTF-8.
- `.sps` con la sintaxis SPSS necesaria para cargar el `.raw` y reconstruir la base.

El repositorio incluye un ejemplo completo en `Example\SPSSExample.dpr` con 27 variables y 10 casos, cubriendo todos los formatos soportados, etiquetas, etiquetas de valor, valores perdidos y cadenas cortas/largas.

## Estructura

```text
Sapiem_SPSS/
├── SPSSDatabase.pas
├── README.md
└── Example/
    ├── SPSSExample.dpr
    ├── SPSSExample.exe
    └── Output/
        ├── ejemplo_spss.sav
        ├── ejemplo_spss_raw.txt
        └── ejemplo_spss_raw.sps
```

`SPSSDatabase.dcu` y los archivos de `Example\Output` son artefactos regenerables.

## Requisitos

- Delphi 13 Florence / BDS 37.0.
- Sin paquetes de terceros para compilar ni ejecutar.

El código fuente Delphi está en ASCII; para caracteres especiales en literales se usan escapes como `'A'#$00F1'o de nacimiento'`.

## Compilación

Desde la raíz del repositorio:

```powershell
& "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\dcc32.exe" SPSSDatabase.pas
& "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\dcc32.exe" Example\SPSSExample.dpr
```

Ejecutar el ejemplo desde `Example`:

```powershell
cd Example
.\SPSSExample.exe
```

El primer argumento opcional es el directorio de salida:

```powershell
.\SPSSExample.exe "C:\ruta\salida"
```

Salida esperada:

```text
Variables: 27
Casos: 10
SAV: ...\ejemplo_spss.sav
RAW: ...\ejemplo_spss_raw.txt
SPS: ...\ejemplo_spss_raw.sps
```

## Uso rápido

```pascal
uses
  System.SysUtils, SPSSDatabase;

function SPSSDate(Y, M, D: Word): Double;
begin
  Result := (Trunc(EncodeDate(Y, M, D)) + 115859) * 86400.0;
end;

procedure CrearBase;
var
  DB: TSPSSDatabase;
  V: TSPSSVariable;
begin
  DB := TSPSSDatabase.Create;
  try
    DB.FileLabel := 'Base de ejemplo';
    DB.Notes.Add('Generada con SPSSDatabase.pas.');

    V := DB.AddNumeric('idRegistro', ftNumeric, 8, 0, 'Identificador');
    V.DisplayWidth := 10;

    V := DB.AddNumeric('sexo', ftNumeric, 1, 0, 'Sexo');
    V.Measure := smNominal;
    V.Alignment := saCenter;
    V.AddValueLabel(1.0, 'Masculino');
    V.AddValueLabel(2.0, 'Femenino');
    V.AddValueLabel(9.0, 'No informa');
    V.SetMissingValues([9.0]);

    V := DB.AddNumeric('ingreso', ftComma, 12, 2, 'Ingreso mensual');
    V.SetMissingRange(-1.0E15, 0.0);

    V := DB.AddNumeric('fechaNacimiento', ftDate, 11, 0, 'Fecha de nacimiento');

    V := DB.AddString('zona', 8, 'Zona');
    V.AddValueLabel('NORTE', 'Zona norte');
    V.AddValueLabel('X', 'No informa');
    V.SetMissingValues(['X']);

    DB.AddCase([
      1, 1, 1250.50, SPSSDate(1990, 5, 20), SPSSMiss
    ]);

    DB.SaveToSav('salida.sav');
    DB.SaveToRaw('salida_raw.txt', 'salida_raw.sps');
  finally
    DB.Free;
  end;
end;
```

`SaveToRaw` escribe el archivo de datos en `ADataFileName` y la sintaxis en `ASyntaxFileName`. La ruta absoluta del archivo de datos se incluye en el `DATA LIST` usando `/` como separador.

## API pública

### Enumeraciones

```pascal
TSPSSMeasure = (smNominal, smOrdinal, smScale);
TSPSSAlignment = (saLeft, saCenter, saRight);
TSPSSMissingKind = (mkNone, mkValues, mkRange, mkRangeWithValue);

TSPSSFormatType = (
  ftAuto, ftNumeric, ftComma, ftDot, ftDollar, ftPercent, ftScientific,
  ftString, ftDate, ftADate, ftEDate, ftJDate, ftSDate, ftTime, ftDTime,
  ftDateTime, ftQyr, ftMoyr, ftWkyr, ftMTime, ftYmdHms, ftWkDay, ftMonth
);
```

- `ftAuto` solo se acepta al crear variables y se convierte en `ftNumeric`.
- `EInvalidSPSSData` es la excepción lanzada ante datos inválidos o valores que no caben en el formato.

### `TSPSSValue`

Representa un valor de caso.

```pascal
TSPSSValue = record
  IsMissing: Boolean;
  IsText: Boolean;
  Number: Double;
  Text: string;
  ...
end;
```

Constructores y helpers:

```pascal
TSPSSValue.Num(125.5)
TSPSSValue.Str('NORTE')
TSPSSValue.Miss

SPSSNum(125.5)
SPSSStr('NORTE')
SPSSMiss
```

También hay operadores implícitos desde `Double`, `Integer` y `string`:

```pascal
DB.AddCase([1, 2.5, 'NORTE', SPSSMiss]);
```

- `SPSSMiss` se guarda como `SYSMIS` en SAV y como campo en blanco en raw.
- Los valores perdidos definidos con `SetMissingValues`, `SetMissingRange` o `SetMissingRangeWithValue` son valores reales almacenados en los casos y marcados como perdidos en los metadatos. Por ejemplo, `sexo = 9` con `SetMissingValues([9.0])` conserva el valor `9`.

### `TSPSSVariable`

Propiedades editables:

| Propiedad | Tipo | Descripción |
|---|---|---|
| `LabelText` | `string` | Etiqueta de variable. |
| `Measure` | `TSPSSMeasure` | Nivel de medida. Por defecto `smScale` en numéricas y `smNominal` en cadenas. |
| `Alignment` | `TSPSSAlignment` | Por defecto `saRight` en numéricas y `saLeft` en cadenas. |
| `DisplayWidth` | `Integer` | Ancho de visualización. Si es `<= 0`, el SAV usa `8` y el raw escribe `8`. |

Propiedades de solo lectura:

`Name`, `Format`, `Width`, `Decimals`, `IsString`, `ValueLabelCount`, `ValueLabels[Index]`, `MissingKind`, `MissingValueCount`, `MissingValues[Index]`, `MissingTextCount`, `MissingTexts[Index]`.

Métodos:

```pascal
procedure AddValueLabel(const AValue: Double; const ALabelText: string); overload;
procedure AddValueLabel(const AValue: string; const ALabelText: string); overload;
procedure ClearValueLabels;

procedure SetMissingValues(const AValues: array of Double); overload;
procedure SetMissingValues(const AValues: array of string); overload;
procedure SetMissingRange(const AFrom, ATo: Double);
procedure SetMissingRangeWithValue(const AFrom, ATo, AExtra: Double);
procedure ClearMissing;
```

Reglas:

- Una variable numérica admite hasta 3 valores perdidos discretos, un rango `From < To` o un rango con un valor extra.
- Una variable de cadena admite de 1 a 3 valores perdidos discretos, cada uno de hasta `Min(Width, 8)` bytes UTF-8.
- Las etiquetas de valor deben tener entre 1 y 120 bytes UTF-8. La clave debe ser numérica o texto no vacío que quepa en el ancho de la variable.
- No se permiten saltos de línea en etiquetas, valores perdidos ni claves/etiquetas de valor al exportar a raw.
- No se soportan los sentinelas `LO`/`HI`; los extremos de rangos deben ser números finitos.

### `TSPSSDatabase`

Propiedades:

| Propiedad | Tipo | Descripción |
|---|---|---|
| `Variables[Index]` | `TSPSSVariable` | Variable por índice; propiedad predeterminada. |
| `VariableCount` | `Integer` | Cantidad de variables. |
| `Cases[Index]` | `TSPSSValueArray` | Caso por índice. |
| `CaseCount` | `Integer` | Cantidad de casos. |
| `FileLabel` | `string` | Etiqueta del archivo. En SAV se trunca a 64 bytes UTF-8. |
| `Notes` | `TStringList` | Notas de archivo. Solo se escriben en SAV; máximo 80 bytes UTF-8 por línea. |

Métodos:

```pascal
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
```

Reglas de construcción:

- Nombres válidos SPSS: 1 a 64 caracteres, comienzan con letra o `@`, usan letras, dígitos, `_`, `.`, `$`, `#`, `@`, no terminan en `.` y no son palabras reservadas (`ALL`, `AND`, `BY`, `EQ`, `GE`, `GT`, `LE`, `LT`, `NE`, `NOT`, `OR`, `TO`, `WITH`).
- Los nombres son únicos sin distinguir mayúsculas/minúsculas.
- `AddString` acepta anchos de 1 a 32767. Las numéricas aceptan ancho 1..255 y decimales 0..255; las fechas/horas fuerzan decimales a 0.
- No se pueden agregar variables después de agregar casos; primero debe llamarse `ClearCases`.
- `AddCase` valida cantidad de valores y tipos (numérico/texto), salvo `SPSSMiss`.
- `Clear` elimina casos, variables, notas y etiqueta de archivo; `ClearCases` solo elimina los casos.
- `SaveToSav` y `SaveToRaw` validan la base antes de escribir y eliminan archivos parciales si ocurre un error.

## Formatos soportados

| Enum | Formato SPSS | Default W.D | Ejemplo raw |
|---|---|---:|---|
| `ftNumeric` | `F` | `8.2` | `12.75` con `F8.2`; `18.5` con `F8.1` |
| `ftComma` | `COMMA` | `10.2` | `1250.50` |
| `ftDot` | `DOT` | `10.2` | `0,05` |
| `ftDollar` | `DOLLAR` | `12.2` | `12.75` |
| `ftPercent` | `PCT` | `8.2` | `18.50` |
| `ftScientific` | `E` | `12.3` | `125.75` o `1.258E+002` |
| `ftString` | `A` | ancho indicado | texto UTF-8 alineado a la izquierda |
| `ftDate` | `DATE` | `11.0` | `20-MAY-1975` |
| `ftADate` | `ADATE` | `10.0` | `05/20/1975` |
| `ftEDate` | `EDATE` | `10.0` | `20.05.1975` |
| `ftJDate` | `JDATE` | `7.0` | `2024015` |
| `ftSDate` | `SDATE` | `10.0` | `2024/01/15` |
| `ftTime` | `TIME` | `8.0` | `14:30:45` |
| `ftDTime` | `DTIME` | `20.0` | `1 00:00:00` |
| `ftDateTime` | `DATETIME` | `20.0` | `15-JAN-2024 14:30:45` |
| `ftQyr` | `QYR` | `8.0` | `1 Q 2024` |
| `ftMoyr` | `MOYR` | `8.0` | `JAN 2024` |
| `ftWkyr` | `WKYR` | `10.0` | ` 3 WK 2024` |
| `ftMTime` | `MTIME` | `8.0` | `870:45` para 52245 segundos |
| `ftYmdHms` | `YMDHMS` | `20.0` | `2024-01-15 14:31:00` |
| `ftWkDay` | `WKDAY` | `9.0` | `MONDAY` (`1=SUNDAY` … `7=SATURDAY`) |
| `ftMonth` | `MONTH` | `9.0` | `JANUARY` (`1=JANUARY` … `12=DECEMBER`) |

Notas:

- `ftComma` usa `.` como separador decimal en raw; `ftDot` usa `,`. Ninguno emite separador de miles.
- `ftPercent` no multiplica por 100: `18.5` con `PCT8.2` se muestra como `18.50%`.
- `ftDollar` acepta un número plano en raw, sin `$`.
- `ftTime`, `ftDTime` y `ftMTime` reciben segundos totales. `ftTime` usa `H:MM:SS`, `ftDTime` usa `D HH:MM:SS` y `ftMTime` usa minutos totales `M:SS`.
- `ftWkDay` y `ftMonth` reciben el entero del día/mes y rellenan con espacios hasta el ancho.

### Fechas y horas

Las fechas y horas se almacenan en SAV como segundos desde `1582-10-14` (época SPSS), no como `TDateTime` de Delphi.

```pascal
function SPSSDate(Y, M, D: Word): Double;
begin
  Result := (Trunc(EncodeDate(Y, M, D)) + 115859) * 86400.0;
end;

function SPSSDateTime(Y, M, D, H, Mi, S: Integer): Double;
begin
  Result := SPSSDate(Y, M, D) + H * 3600 + Mi * 60 + S;
end;
```

La conversión inversa en la unidad calcula el día SPSS con `Trunc(Value / 86400.0)` y los segundos restantes con `Round(...)`, ajustando el día si el redondeo llega a 86400.

## Notas de implementación

### SAV

- Archivo `$FL2`, little endian, `layout_code = 2`, sin compresión, UTF-8 declarado con subtype 20.
- Soporta nombres largos (subtype 13), cadenas de más de 255 bytes mediante very long strings (tipo 255, variables fantasma y subtype 14), etiquetas/valores perdidos de cadenas largas (subtypes 21 y 22) y display width/alignment/measure (subtype 11).
- Los nombres cortos de 8 caracteres se generan de forma única cuando hay colisiones.
- `MTIME` y `YMDHMS` se escriben como `TIME`/`DATETIME` en el registro de variable (códigos legacy 21/22) más la extensión subtype 25 con los formatos extendidos 85/86. SPSS 27 los muestra como `MTIME8`/`YMDHMS20`.
- ReadStat/pyreadstat no interpreta subtype 25 y reporta `TIME8`/`DATETIME20` para esos dos formatos.
- `SYSMIS` usa el patrón de bits `$FFEFFFFFFFFFFFFF`.

### RAW y SPS

- Cada caso es una fila de ancho fijo terminada en CRLF; cada campo ocupa exactamente `Width` bytes.
- Cadenas: UTF-8, alineadas a la izquierda y truncadas de forma segura a `Width` bytes. Numéricas/fechas: alineadas a la derecha. `ftMTime` y `ftYmdHms`: alineadas a la izquierda.
- Los tokens numéricos preservan hasta 15 dígitos significativos, agregan ceros hasta `Decimals` y conservan decimales extra para no perder precisión. Esto evita que SPSS aplique decimales implícitos cuando el token no trae separador decimal.
- Si un token no cabe en el ancho del campo se lanza `EInvalidSPSSData`.
- La sintaxis generada ejecuta `DATA LIST ... FIXED RECORDS=1`, `EXECUTE.`, `FORMAT` (para restaurar formatos que SPSS expande), `FILE LABEL`, `VARIABLE WIDTH`, `VARIABLE ALIGNMENT`, `VARIABLE LABELS`, `VALUE LABELS`, `MISSING VALUES` y `VARIABLE LEVEL`.
- `MTIME` se alinea a la izquierda para evitar un problema de interpretación de SPSS 27 cuando el campo tiene varios espacios iniciales y está precedido por `DTIME`/`DATETIME` en el mismo `DATA LIST`. `YMDHMS` también se alinea a la izquierda.

### Limitaciones

- Las notas de archivo (`DB.Notes`) solo se escriben en SAV, no en raw.
- No se escriben marcas de creación/modificación reproducibles desde la sintaxis raw.
- No se soportan `LO`/`HI` en rangos de valores perdidos.
- No se genera compresión en SAV.
- Las cadenas se truncan a `Width` bytes UTF-8 tanto en SAV como en raw.
