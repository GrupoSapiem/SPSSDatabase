# SPSSDatabase.pas

Unidad Delphi 13 Florence para construir y exportar bases de datos SPSS sin dependencias externas de ejecución. Genera:

- Archivos `.sav` sin compresión, en UTF-8, compatibles con IBM SPSS Statistics 27 y pyreadstat.
- Archivos `.raw` de ancho fijo en UTF-8, acompañados de sintaxis `.sps` para reconstruir la base en SPSS.

El ejemplo incluido (`Example\SPSSExample.dpr`) crea una base de 27 variables y 10 casos que cubre todos los formatos de variable soportados, etiquetas, etiquetas de valor, valores perdidos, cadenas cortas y cadenas muy largas.

## Estado de validación

Validado con IBM SPSS Statistics 27 y pyreadstat 1.3.8:

- SAV leído por SPSS: 27 variables, 10 casos.
- Roundtrip SAV → RAW/SPS → SAV en SPSS: **0 diferencias de metadatos y 0 diferencias de valores**.
- Roundtrip comparado con pyreadstat: valores exactos (`pandas.testing.assert_frame_equal`), etiquetas, etiquetas de valor, missing, measure, display width, alignment, file label y formatos originales (`original_variable_types`) idénticos.
- Únicas diferencias pyreadstat esperadas: `notes` (la sintaxis raw no puede escribir notas de archivo) y `creation_time`/`modification_time`.
- SPSS 27 reconoce `MTIME8` y `YMDHMS20` tanto en el SAV como tras cargar el RAW/SPS.
- pyreadstat/ReadStat no interpreta la extensión subtype 25 del SAV y reporta `TIME8`/`DATETIME20` para `MTIME`/`YMDHMS`; SPSS sí muestra los formatos correctos.

El ejemplo fue validado con estos rangos de perdidos, entre otros:

- `sexo`: valor perdido `9`.
- `estratoSocio`: valor perdido `0`.
- `ingresoMensual`: rango `-1E15 THRU 0`.
- `codigoZona`: `"X"`.
- `departamento`: `"SIN DATO"`.
- `observaciones`: `"SIN DATO"`.
- `temperaturaPromedio`: rango `-50 THRU -10` más valor `999`.

## Archivos del proyecto

```text
Sapiem_SPSS/
├── SPSSDatabase.pas              Unidad principal
├── README.md
└── Example/
    ├── SPSSExample.dpr           Ejemplo completo de uso
    ├── SPSSExample.exe           Ejecutable compilado del ejemplo
    └── Output/
        ├── ejemplo_spss.sav
        ├── ejemplo_spss_raw.txt
        └── ejemplo_spss_raw.sps
```

`SPSSDatabase.dcu` y los archivos de `Output` son artefactos regenerables.

## Requisitos

### Compilación

- Delphi 13 Florence / BDS 37.0.
- No se requieren paquetes de terceros para compilar ni ejecutar la unidad.
- El código fuente Delphi está en ASCII. Para acentos o caracteres especiales en literales se usan escapes como `'A'#$00F1'o de nacimiento'`.

### Validación opcional

- IBM SPSS Statistics 27 con Python de SPSS (`statisticspython3.bat`).
- Python 3.14 con `pandas` y `pyreadstat` para inspección y comparación de SAV.
- `pypdf` solo se usó durante la investigación de la documentación de formatos, no es necesario para el proyecto.

## Compilación y ejecución

Desde la raíz del proyecto:

```powershell
& "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\dcc32.exe" SPSSDatabase.pas
& "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\dcc32.exe" Example\SPSSExample.dpr
```

Ejecutar el ejemplo desde `Example` para que la salida quede en `Example\Output`:

```powershell
cd Example
.\SPSSExample.exe
```

El primer parámetro opcional del ejemplo es el directorio de salida:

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

procedure CrearEjemplo;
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

`SaveToRaw` escribe dos archivos: los datos crudos en `ADataFileName` y la sintaxis SPSS en `ASyntaxFileName`. La ruta absoluta del archivo de datos se incrusta en el `DATA LIST` de la sintaxis, usando `/` como separador.

## API pública

### Tipos y enumeraciones

#### `TSPSSMeasure`

```pascal
TSPSSMeasure = (smNominal, smOrdinal, smScale);
```

#### `TSPSSAlignment`

```pascal
TSPSSAlignment = (saLeft, saCenter, saRight);
```

#### `TSPSSFormatType`

```pascal
TSPSSFormatType = (
  ftAuto, ftNumeric, ftComma, ftDot, ftDollar, ftPercent, ftScientific,
  ftString, ftDate, ftADate, ftEDate, ftJDate, ftSDate, ftTime, ftDTime,
  ftDateTime, ftQyr, ftMoyr, ftWkyr, ftMTime, ftYmdHms, ftWkDay, ftMonth
);
```

`ftAuto` solo se acepta en `AddVariable`/`AddNumeric` y se convierte en `ftNumeric`. `ftString` se usa con `AddString` o con `AddVariable` pasando `ftString`.

#### `TSPSSMissingKind`

```pascal
TSPSSMissingKind = (mkNone, mkValues, mkRange, mkRangeWithValue);
```

#### `EInvalidSPSSData`

Excepción lanzada ante datos inválidos, valores que no caben en el ancho del campo raw, formato incorrecto, etc.

### `TSPSSValue`

Registro que representa un valor de caso:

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

También existen operadores implícitos desde `Double`, `Integer` y `string`, por lo que se puede escribir:

```pascal
DB.AddCase([1, 2.5, 'NORTE', SPSSMiss]);
```

Semántica de perdidos:

- `SPSSMiss` se guarda como `SYSMIS` en SAV y como campo en blanco en raw.
- Los valores perdidos definidos con `SetMissingValues`, `SetMissingRange` o `SetMissingRangeWithValue` son valores reales almacenados en los casos y marcados como perdidos en los metadatos. Por ejemplo, un caso con `sexo = 9` y `SetMissingValues([9.0])` mantiene el valor `9`.

### `TSPSSVariable`

Representa una variable de la base.

Propiedades de lectura/escritura:

| Propiedad | Tipo | Descripción |
|---|---|---|
| `LabelText` | `string` | Etiqueta de variable. |
| `Measure` | `TSPSSMeasure` | Nivel de medida: nominal, ordinal o escala. Por defecto `smScale` para numéricas y `smNominal` para cadenas. |
| `Alignment` | `TSPSSAlignment` | Alineación de visualización. Por defecto `saRight` para numéricas y `saLeft` para cadenas. |
| `DisplayWidth` | `Integer` | Ancho de visualización. Si es `<= 0`, el SAV usa `8` y el raw escribe `VARIABLE WIDTH ... (8)`. |

Propiedades de solo lectura:

| Propiedad | Tipo |
|---|---|
| `Name` | `string` |
| `Format` | `TSPSSFormatType` |
| `Width` | `Integer` |
| `Decimals` | `Integer` |
| `IsString` | `Boolean` |
| `ValueLabelCount` | `Integer` |
| `ValueLabels[Index]` | `TSPSSValueLabel` |
| `MissingKind` | `TSPSSMissingKind` |
| `MissingValueCount` | `Integer` |
| `MissingValues[Index]` | `Double` |
| `MissingTextCount` | `Integer` |
| `MissingTexts[Index]` | `string` |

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

Reglas principales:

- Una variable numérica admite hasta 3 valores perdidos discretos, un rango `From < To`, o un rango con un valor extra.
- Una variable de cadena admite entre 1 y 3 valores perdidos discretos, cada uno de hasta `Min(Width, 8)` bytes UTF-8.
- Las etiquetas de valor deben tener entre 1 y 120 bytes UTF-8. La clave debe ser numérica para variables numéricas y texto no vacío que quepa en el ancho para variables de cadena.
- No se permiten saltos de línea en etiquetas, valores perdidos ni claves/etiquetas de valor cuando se va a exportar a raw.
- No están soportados los sentinelas `LO` y `HI` de SPSS para rangos de perdidos; los extremos deben ser números finitos.

### `TSPSSDatabase`

Propiedades:

| Propiedad | Tipo | Descripción |
|---|---|---|
| `Variables[Index]` | `TSPSSVariable` | Variable por índice; es la propiedad predeterminada. |
| `VariableCount` | `Integer` | Cantidad de variables. |
| `Cases[Index]` | `TSPSSValueArray` | Caso por índice. |
| `CaseCount` | `Integer` | Cantidad de casos. |
| `FileLabel` | `string` | Etiqueta del archivo. En SAV se trunca a 64 bytes UTF-8. |
| `Notes` | `TStringList` | Notas de archivo. Solo se escriben en SAV; cada línea puede tener hasta 80 bytes UTF-8. |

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

- Los nombres se validan como nombres de variable SPSS: 1 a 64 caracteres, comienzan con letra o `@`, usan letras, dígitos, `_`, `.`, `$`, `#`, `@`, no terminan en `.` y no son palabras reservadas (`ALL`, `AND`, `BY`, `EQ`, `GE`, `GT`, `LE`, `LT`, `NE`, `NOT`, `OR`, `TO`, `WITH`).
- Los nombres son únicos sin distinguir mayúsculas/minúsculas.
- No se pueden agregar variables después de agregar casos; lanza `EInvalidSPSSData`. Para agregar más variables primero hay que llamar `ClearCases`.
- `AddCase` valida que la cantidad de valores coincida con la cantidad de variables y que los tipos correspondan (numérico/texto), salvo `SPSSMiss`.
- `Clear` elimina casos, variables, notas y etiqueta de archivo. `ClearCases` solo elimina los casos.
- `SaveToSav` y `SaveToRaw` validan toda la base antes de escribir. Si ocurre un error, eliminan los archivos parciales generados.
- `SaveToSav` no genera compresión; `SaveToRaw` requiere que los nombres de ambos archivos no estén vacíos.

## Formatos soportados

La tabla muestra el nombre SPSS, el código de formato usado en el registro de variable del SAV, el ancho/decimales por defecto y un ejemplo del token generado en raw. El ancho y los decimales se pueden personalizar al crear la variable.

| Enum Delphi | Formato SPSS | Código SAV | Default W.D | Ejemplo raw |
|---|---|---:|---:|---|
| `ftNumeric` | `F` | 5 | `8.2` | `12.75` con `F8.2`; `18.5` con `F8.1` |
| `ftComma` | `COMMA` | 3 | `10.2` | `1250.50` |
| `ftDot` | `DOT` | 32 | `10.2` | `0,05` |
| `ftDollar` | `DOLLAR` | 4 | `12.2` | `12.75` |
| `ftPercent` | `PCT` | 31 | `8.2` | `18.50` |
| `ftScientific` | `E` | 17 | `12.3` | `125.75`, o `1.258E+002` si no cabe |
| `ftString` | `A` | 1 | ancho indicado | texto UTF-8 alineado a la izquierda |
| `ftDate` | `DATE` | 20 | `11.0` | `20-MAY-1975` |
| `ftADate` | `ADATE` | 23 | `10.0` | `05/20/1975` |
| `ftEDate` | `EDATE` | 38 | `10.0` | `20.05.1975` |
| `ftJDate` | `JDATE` | 24 | `7.0` | `2024015` |
| `ftSDate` | `SDATE` | 39 | `10.0` | `2024/01/15` |
| `ftTime` | `TIME` | 21 | `8.0` | `14:30:45` |
| `ftDTime` | `DTIME` | 25 | `20.0` | `1 00:00:00` |
| `ftDateTime` | `DATETIME` | 22 | `20.0` | `15-JAN-2024 14:30:45` |
| `ftQyr` | `QYR` | 29 | `8.0` | `1 Q 2024` |
| `ftMoyr` | `MOYR` | 28 | `8.0` | `JAN 2024` |
| `ftWkyr` | `WKYR` | 30 | `10.0` | ` 3 WK 2024` |
| `ftMTime` | `MTIME` | 21 + subtype 25 (85) | `8.0` | `870:45` para 52245 segundos |
| `ftYmdHms` | `YMDHMS` | 22 + subtype 25 (86) | `20.0` | `2024-01-15 14:31:00` |
| `ftWkDay` | `WKDAY` | 26 | `9.0` | `MONDAY` (`1=SUNDAY` … `7=SATURDAY`) |
| `ftMonth` | `MONTH` | 27 | `9.0` | `JANUARY` (`1=JANUARY` … `12=DECEMBER`) |

Notas de formatos:

- `ftComma`: el token raw usa `.` como separador decimal y no emite separador de miles.
- `ftDot`: el token raw usa `,` como separador decimal y no emite separador de miles.
- `ftPercent`: el valor se almacena tal cual, sin multiplicar por 100. `18.5` con `PCT8.2` se muestra como `18.50%`.
- `ftDollar`: el token raw puede ser un número plano, sin `$`.
- `ftScientific`: se intenta preservar el valor con `GeneralNumberText` si cabe en el ancho; si no cabe, se usa notación científica con `Decimals`.
- `ftTime`, `ftDTime`, `ftMTime` reciben segundos totales. `ftTime` usa `H:MM:SS`; `ftDTime` usa `D HH:MM:SS`; `ftMTime` usa minutos totales `M:SS`.
- `ftWkDay` y `ftMonth` reciben el número entero del día/mes y rellenan con espacios hasta el ancho.
- Las fechas y horas se almacenan en SAV como segundos desde `1582-10-14` (época SPSS), no como `TDateTime` de Delphi. El ejemplo define:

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

`SerialDateParts` en la unidad hace la conversión inversa:

```pascal
SPSSDay := Trunc(Value / 86400.0);
SecsOfDay := Round(Value - SPSSDay * 86400.0);
if SecsOfDay >= 86400 then
begin
  Inc(SPSSDay);
  Dec(SecsOfDay, 86400);
end;
```

## Detalles técnicos del SAV

- Archivo `$FL2`, little endian, `layout_code = 2`, sin compresión (`compression = 0`).
- Codificación UTF-8 declarada con subtype 20 (`"UTF-8"`).
- Registro de documento tipo 6 para notas de archivo.
- Registros de etiquetas de variable y de valor (tipos 3 y 4), con registros de continuación cuando corresponde.
- Registro de información entera subtype 3 y registro de información de punto flotante subtype 4.
- Registro de parámetros de visualización subtype 11: display width, alignment y measure.
- Nombres largos de variable en subtype 13.
- Cadenas de más de 255 bytes mediante el esquema de very long strings: variable principal tipo 255 con formato `A255`, variables fantasma y subtype 14.
- Etiquetas de valor para cadenas largas en subtype 21.
- Valores perdidos de cadenas largas en subtype 22.
- Nombres cortos de 8 caracteres en el registro de variable. Si dos nombres largos colisionan en los primeros 8 caracteres se genera un nombre único; para variables muy largas se generan nombres fantasma únicos.
- Cantidad de casos en el registro de terminación y en un registro de extensión subtype 16.
- Registro de terminación con doble `999.0` y `0`.
- Datos escritos como `Double` IEEE-754 para numéricas y bytes UTF-8 rellenados con espacios para cadenas; las cadenas de más de 255 bytes se segmentan en bloques de 255 bytes más padding.
- `SYSMIS` se escribe con el patrón de bits `$FFEFFFFFFFFFFFFF`.

### Codificación especial de `MTIME` y `YMDHMS`

IBM SPSS Statistics 27 sí entiende `MTIME` y `YMDHMS` en sintaxis, pero en el SAV no usa los códigos 40/41 de ReadStat/PSPP. El formato real se escribe así:

- En el registro de variable:
  - `ftMTime` usa el código legacy `21` (`TIME`).
  - `ftYmdHms` usa el código legacy `22` (`DATETIME`).
- En la extensión subtype 25 se guardan los formatos extendidos:
  - `rec_type = 7`, `subtype = 25`, `size = 1`, `count = total de bytes del payload`.
  - Por cada variable: `Int32 name_len`, nombre largo UTF-8, `Int32 print_fmt`, `Int32 write_fmt`.
  - Código extendido `85 (0x55)` = `MTIME`.
  - Código extendido `86 (0x56)` = `YMDHMS`.
  - Codificación del formato: `(T shl 16) or (W shl 8) or D`.

Esta combinación hace que SPSS 27 muestre `MTIME8` y `YMDHMS20`. ReadStat/pyreadstat no procesa subtype 25 y reporta los formatos legacy `TIME8` y `DATETIME20`.

La extensión subtype 25 se escribe después de las extensiones `3, 4, 11, 13, 14, 16, 20, 21, 22` y antes de la terminación/datos.

## Detalles técnicos del RAW y la sintaxis SPS

### Archivo de datos

- Ancho fijo, una fila por caso, terminada en CRLF.
- Cada campo ocupa exactamente `Width` bytes.
- Las cadenas se codifican en UTF-8 y se alinean a la izquierda.
- Las numéricas y fechas se alinean a la derecha.
- `ftMTime` y `ftYmdHms` se alinean a la izquierda (ver quirk de SPSS abajo).
- Un valor `SPSSMiss` deja el campo lleno de espacios.
- Las cadenas se truncan de forma segura a `Width` bytes UTF-8, sin partir caracteres multibyte.
- Si un token numérico no cabe en el ancho, se lanza `EInvalidSPSSData` con el nombre de la variable y el ancho.

### Tokens numéricos raw

Los valores numéricos no usan simplemente el formato general de coma flotante; se genera un token que evita la interpretación de decimales implícitos de SPSS:

- Se parte de una representación decimal con hasta 15 dígitos significativos.
- Si aparece notación exponencial, se expande a notación decimal para los formatos `F`, `COMMA`, `DOT`, `DOLLAR` y `PCT`.
- Se agregan ceros hasta alcanzar al menos `Decimals`; si el valor tiene más decimales, se conservan para no perder precisión.
- Para `ftDot`, el separador decimal `.` se reemplaza por `,`.
- Esto es necesario porque, en `DATA LIST` con formatos como `F8.1`, `COMMA12.2`, `DOT10.2`, `DOLLAR12.2` o `PCT8.2`, si el token no incluye separador decimal SPSS aplica decimales implícitos y divide el valor por una potencia de 10. Por ejemplo, `18` en un campo `F8.1` se interpretaría como `1.8`.

### Sintaxis generada

Orden de comandos:

1. `DATA LIST FILE='...' FIXED RECORDS=1` con todos los campos.
2. `EXECUTE.`
3. `FORMAT ... .` para restaurar los formatos exactos.
4. `FILE LABEL ... .`
5. `VARIABLE WIDTH ... .` para todas las variables.
6. `VARIABLE ALIGNMENT ... .` para las variables cuya alineación no es la predeterminada.
7. `VARIABLE LABELS ... .`
8. `VALUE LABELS ... .`
9. `MISSING VALUES ... .`
10. `VARIABLE LEVEL ... .`

#### `FORMAT` de restauración

SPSS `DATA LIST` expande automáticamente algunos formatos de salida. Se observó con SPSS 27:

| Formato solicitado | Formato resultante tras `DATA LIST` |
|---|---|
| `F8.1` | `F9.1` |
| `F8.2` | `F9.2` |
| `F8.0` | `F8` (sin cambio) |
| `COMMA12.2` | `COMMA16.2` |
| `DOT10.2` | `DOT13.2` |
| `DOLLAR12.2` | `DOLLAR17.2` |
| `PCT8.2` | `PCT10.2` |
| `E12.3` | sin cambio |
| Formatos de fecha/hora | sin cambio |

Por eso la sintaxis emite un comando `FORMAT` después de `EXECUTE.` para `ftNumeric` con decimales `> 0`, `ftComma`, `ftDot`, `ftDollar` y `ftPercent`. El comando restaura el formato exacto; por ejemplo `FORMAT x (F8.1) y (COMMA12.2) ... .`

#### `FILE LABEL`

Se emite después de `DATA LIST`/`EXECUTE.`. Si se emite antes de que exista la base activa, SPSS puede ignorarlo al reemplazar la base con `DATA LIST`, dejando el SAV sin etiqueta de archivo.

#### `VARIABLE WIDTH` y `VARIABLE ALIGNMENT`

La sintaxis emite `VARIABLE WIDTH` para todas las variables con el ancho efectivo (`DisplayWidth` o `8` si es `<= 0`), y `VARIABLE ALIGNMENT` para las que difieren de la alineación predeterminada (izquierda para cadenas, derecha para numéricas). Esto preserva display width y alignment en el roundtrip.

#### Quirk de `MTIME` en SPSS 27

SPSS 27 puede interpretar mal campos `MTIME` alineados a la derecha con tres o más espacios iniciales cuando en el mismo `DATA LIST FIXED` los preceden variables `DTIME` o `DATETIME`. Por ejemplo, `"  870:45"` podía convertirse en `56702` en lugar de `52245`.

La solución es alinear `MTIME` a la izquierda y rellenar con espacios finales. También se alinea `YMDHMS` a la izquierda por seguridad. Los campos `MTIME` y `YMDHMS` alineados a la izquierda se interpretan correctamente incluso después de `DATETIME`/`DTIME`.

### Limitaciones del RAW

- Las notas de archivo (`DB.Notes`) no se exportan a raw; los comandos de sintaxis no equivalen al registro de notas del SAV.
- Las marcas de creación/modificación del SAV no se pueden reproducir desde la sintaxis.
- Los valores numéricos están limitados por el ancho del campo; si el token no cabe se produce error, no se redondea silenciosamente.
- Las cadenas se truncan a `Width` bytes UTF-8 al escribir tanto SAV como raw.
- Las etiquetas, etiquetas de valor, valores perdidos, measure, display width, alignment, file label y formatos sí se reconstruyen en el roundtrip.

## Validación realizada

### SPSS 27

Se cargó el SAV generado y, en una sesión limpia, se ejecutó:

```spss
NEW FILE.
INSERT FILE='...\ejemplo_spss_raw.sps'.
```

Se compararon:

- Cantidad de variables y casos: 27 y 10.
- Formatos con `spss.GetVariableFormat`.
- Etiquetas con `spss.GetVariableLabel`.
- Nivel de medida con `spss.GetVariableMeasurementLevel`.
- Tipo con `spss.GetVariableType`.
- Valores perdidos con `spss.GetVarMissingValues`.
- Todos los valores de los 10 casos.

Resultados del roundtrip SPSS:

```text
META DIFFS 0
VALUE DIFFS 0
```

Formatos especiales verificados en ambos lados:

```text
SAV ('duracionLlamada', ..., 'MTIME8', 'scale', ...)
RAW ('duracionLlamada', ..., 'MTIME8', 'scale', ...)
SAV ('marcaTiempoSistema', ..., 'YMDHMS20', 'scale', ...)
RAW ('marcaTiempoSistema', ..., 'YMDHMS20', 'scale', ...)
```

Importante: no hacer `GET FILE` del SAV y luego `INSERT FILE` del `.sps` en la misma base sin `NEW FILE.`; se observó contaminación de formatos en ese escenario. Usar `NEW FILE.` antes del `INSERT` o sesiones separadas.

### pyreadstat

Se comparó el SAV original con el SAV guardado tras cargar el RAW/SPS:

```python
import pyreadstat
import pandas as pd

original, meta_original = pyreadstat.read_sav(
    "ejemplo_spss.sav",
    disable_datetime_conversion=True,
    user_missing=True,
)
roundtrip, meta_roundtrip = pyreadstat.read_sav(
    "roundtrip.sav",
    disable_datetime_conversion=True,
    user_missing=True,
)

pd.testing.assert_frame_equal(original, roundtrip, check_exact=True, check_dtype=True)
```

Resultado:

- `original.shape == roundtrip.shape == (10, 27)`.
- Valores exactos (`assert_frame_equal` con `check_exact=True`).
- Coinciden: `column_names_to_labels`, `value_labels`/`variable_value_labels`, `variable_measure`, `missing_ranges`, `missing_user_values`, `variable_display_width`, `variable_alignment`, `variable_storage_width`, `original_variable_types`, `readstat_variable_types`, `file_label`, `file_encoding`, `file_format`, `table_name`, `mr_sets`, `variable_to_label`, `number_columns` y `number_rows`.
- Solo difieren `notes` (limitación esperada del raw) y las marcas de tiempo `creation_time`/`modification_time`.

Con `user_missing=True`, pyreadstat devuelve los rangos de perdidos; sin esa opción `missing_ranges` aparece vacío.

Para comparar valores exactos de fechas y horas conviene usar `disable_datetime_conversion=True`; de lo contrario pyreadstat convierte las fechas a tipos datetime de pandas.

### Formatos reportados por pyreadstat

pyreadstat/ReadStat no interpreta la extensión subtype 25 y reporta, para el SAV generado:

```text
duracionLlamada      -> TIME8      (SPSS muestra MTIME8)
marcaTiempoSistema   -> DATETIME20 (SPSS muestra YMDHMS20)
```

`original_variable_types` es idéntico entre el SAV original y el roundtrip guardado por SPSS 27; la diferencia es solo la interpretación del formato extendido por parte de ReadStat.

### Comandos de validación usados

- SPSS batch:

```powershell
& "C:\Program Files\IBM\SPSS\Statistics\27\statisticspython3.bat" script_spss.py
```

Dentro del script:

```python
import spss
spss.StartSPSS()
spss.Submit("NEW FILE.")
spss.Submit('INSERT FILE=".../ejemplo_spss_raw.sps".')
# leer metadatos y valores con spss.Cursor, spss.GetVariableFormat, etc.
spss.StopSPSS()
```

- Python/pyreadstat:

```powershell
& "C:\Python314-64\python.exe" script_pyreadstat.py
```

## Notas para mantenimiento

- Mantener el código Delphi en ASCII; usar escapes `#$XXXX` para caracteres no ASCII en literales.
- No agregar comentarios al código salvo que sea necesario.
- Al modificar formatos de fecha/hora, revisar tanto `RenderDateTimeToken` (raw) como `FormatTypeCode`/`EncodeExtendedFormat`/`WriteExtendedFormatsRecord` (SAV).
- Al agregar nuevos formatos numéricos, actualizar también `RawDecimalText`, `RenderRawNumericToken`, `FormatSpecName`, `GetFormatDefaults` y la lista de formatos que requieren `FORMAT` de restauración.
- Si se cambia el formato de `MTIME`/`YMDHMS` en raw, volver a validar el quirk de alineación con SPSS 27 usando variables `DATETIME`/`DTIME` antes de `MTIME`.
