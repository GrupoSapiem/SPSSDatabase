program SPSSExample;

{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.StrUtils, SPSSDatabase;

const
  SPSS_EPOCH_DELTA_DAYS = 115859;

function SPSSDate(Y, M, D: Word): Double;
begin
  Result := (Trunc(EncodeDate(Y, M, D)) + SPSS_EPOCH_DELTA_DAYS) * 86400.0;
end;

function SPSSDateTime(Y, M, D, H, Mi, S: Integer): Double;
begin
  Result := SPSSDate(Y, M, D) + H * 3600 + Mi * 60 + S;
end;

function IncludeSlash(const APath: string): string;
begin
  Result := IncludeTrailingPathDelimiter(APath);
end;

var
  DB: TSPSSDatabase;
  V: TSPSSVariable;
  OutDir, DataFile, RawDataFile, RawSyntaxFile: string;
  LongObs1, LongObs2, LongObs3, LongObs4: string;
begin
  OutDir := ParamStr(1);
  if OutDir = '' then
    OutDir := 'Output';
  OutDir := ExpandFileName(OutDir);
  if not ForceDirectories(OutDir) then
    raise Exception.CreateFmt('No se pudo crear el directorio %s', [OutDir]);
  OutDir := IncludeSlash(OutDir);
  DataFile := OutDir + 'ejemplo_spss.sav';
  RawDataFile := OutDir + 'ejemplo_spss_raw.txt';
  RawSyntaxFile := OutDir + 'ejemplo_spss_raw.sps';

  LongObs1 := 'Paciente con seguimiento mensual. ' + DupeString('Evolucion favorable sin complicaciones. ', 7);
  LongObs2 := 'Se recomienda ' + DupeString('verificar documentacion clinica y administrativa. ', 6);
  LongObs3 := DupeString('Control de calidad realizado por el auditor regional. ', 7);
  LongObs4 := DupeString('Dato adicional de control. ', 12);

  DB := TSPSSDatabase.Create;
  try
    DB.FileLabel := 'Ejemplo SPSS - todos los formatos';
    DB.Notes.Add('Generado por SPSSDatabase.pas usando Delphi 13 Florence.');
    DB.Notes.Add('Incluye formatos numericos, de fecha/hora, cadenas cortas y muy largas.');

    V := DB.AddNumeric('idRegistro', ftNumeric, 8, 0, 'Identificador del registro');
    V.DisplayWidth := 10;

    V := DB.AddNumeric('sexo', ftNumeric, 1, 0, 'Sexo del encuestado');
    V.Measure := smNominal;
    V.Alignment := saCenter;
    V.AddValueLabel(1.0, 'Masculino');
    V.AddValueLabel(2.0, 'Femenino');
    V.AddValueLabel(9.0, 'No informa');
    V.SetMissingValues([9.0]);

    V := DB.AddNumeric('estratoSocio', ftNumeric, 1, 0, 'Estrato socioeconomico');
    V.Measure := smOrdinal;
    V.AddValueLabel(1.0, 'Estrato 1');
    V.AddValueLabel(2.0, 'Estrato 2');
    V.AddValueLabel(3.0, 'Estrato 3');
    V.AddValueLabel(4.0, 'Estrato 4');
    V.AddValueLabel(5.0, 'Estrato 5');
    V.AddValueLabel(6.0, 'Estrato 6');
    V.SetMissingValues([0.0]);

    V := DB.AddNumeric('ingresoMensual', ftComma, 12, 2, 'Ingreso mensual del hogar (COP)');
    V.SetMissingRange(-1.0E15, 0.0);

    V := DB.AddNumeric('descuentoComercial', ftDot, 10, 2, 'Descuento comercial aplicado');
    V.DisplayWidth := 10;

    V := DB.AddNumeric('precioDolar', ftDollar, 12, 2, 'Precio unitario en dolares');

    V := DB.AddNumeric('tasaInteres', ftPercent, 8, 2, 'Tasa de interes efectiva anual (%)');

    V := DB.AddNumeric('poblacionMillones', ftScientific, 12, 3, 'Poblacion total en millones');

    V := DB.AddNumeric('fechaNacimiento', ftDate, 11, 0, 'A'#$00F1'o de nacimiento');

    V := DB.AddNumeric('fechaIngreso', ftADate, 10, 0, 'Fecha de ingreso');

    V := DB.AddNumeric('fechaCorte', ftEDate, 10, 0, 'Fecha de corte');

    V := DB.AddNumeric('diaJuliano', ftJDate, 7, 0, 'Dia juliano de corte');

    V := DB.AddNumeric('fechaRevision', ftSDate, 10, 0, 'Fecha de revision');

    V := DB.AddNumeric('trimestreInforme', ftQyr, 8, 0, 'Trimestre del informe');

    V := DB.AddNumeric('mesInforme', ftMoyr, 8, 0, 'Mes del informe');

    V := DB.AddNumeric('semanaInforme', ftWkyr, 10, 0, 'Semana del informe');

    V := DB.AddNumeric('horaRegistro', ftTime, 8, 0, 'Hora de registro');

    V := DB.AddNumeric('tiempoTranscurrido', ftDTime, 20, 0, 'Tiempo transcurrido');

    V := DB.AddNumeric('fechaHoraRegistro', ftDateTime, 20, 0, 'Fecha y hora de registro');

    V := DB.AddNumeric('duracionLlamada', ftMTime, 8, 0, 'Duracion de la llamada');

    V := DB.AddNumeric('marcaTiempoSistema', ftYmdHms, 20, 0, 'Marca de tiempo del sistema');

    V := DB.AddNumeric('diaSemana', ftWkDay, 10, 0, 'Dia de la semana');
    V.Measure := smNominal;

    V := DB.AddNumeric('mesCalendario', ftMonth, 10, 0, 'Mes calendario');
    V.Measure := smNominal;

    V := DB.AddString('codigoZona', 8, 'Codigo de zona');
    V.AddValueLabel('NORTE', 'Zona norte');
    V.AddValueLabel('SUR', 'Zona sur');
    V.AddValueLabel('CENTRO', 'Zona centro');
    V.AddValueLabel('OESTE', 'Zona oeste');
    V.AddValueLabel('X', 'No informa');
    V.SetMissingValues(['X']);

    V := DB.AddString('departamento', 20, 'Departamento');
    V.AddValueLabel('ANTIOQUIA', 'Antioquia');
    V.AddValueLabel('CUNDINAMARCA', 'Cundinamarca');
    V.AddValueLabel('VALLE DEL CAUCA', 'Valle del Cauca');
    V.AddValueLabel('BOLIVAR', 'Bolivar');
    V.AddValueLabel('ATLANTICO', 'Atlantico');
    V.AddValueLabel('SANTANDER', 'Santander');
    V.AddValueLabel('BOGOT'#$00C1' D.C.', 'Bogot'#$00E1' D.C.');
    V.SetMissingValues(['SIN DATO']);

    V := DB.AddString('observaciones', 300, 'Observaciones del seguimiento');
    V.AddValueLabel('PENDIENTE', 'Pendiente de revision');
    V.AddValueLabel('APROBADO', 'Aprobado sin hallazgos');
    V.AddValueLabel('REVISAR', 'Requiere revision');
    V.SetMissingValues(['SIN DATO']);

    V := DB.AddNumeric('temperaturaPromedio', ftNumeric, 8, 1, 'Temperatura promedio (C)');
    V.SetMissingRangeWithValue(-50.0, -10.0, 999.0);

    DB.AddCase([
      1, 1, 4, 0.0, 0.05, 12.75, 18.5, 51.2,
      SPSSDate(1975, 5, 20), SPSSDate(2020, 3, 1), SPSSDate(2024, 1, 15),
      SPSSDate(2024, 1, 15), SPSSDate(2024, 2, 15), SPSSDate(2024, 1, 1),
      SPSSDate(2024, 1, 1), SPSSDate(2024, 1, 15), 52245, 192600,
      SPSSDateTime(2024, 1, 15, 14, 30, 45), 52245, SPSSDateTime(2024, 1, 15, 14, 31, 0),
      2, 1, 'NORTE', 'ANTIOQUIA', LongObs1, 22.5
    ]);

    DB.AddCase([
      2, 2, 3, 1250.50, 0.10, 9.99, 7.25, 3.845,
      SPSSDate(1982, 11, 3), SPSSDate(2018, 7, 15), SPSSDate(2024, 2, 1),
      SPSSDate(2024, 2, 1), SPSSDate(2024, 3, 1), SPSSDate(2024, 1, 1),
      SPSSDate(2024, 1, 1), SPSSDate(2024, 1, 8), 34245, 3600,
      SPSSDateTime(2024, 2, 1, 9, 30, 45), 192600, SPSSDateTime(2024, 2, 1, 9, 31, 0),
      3, 2, 'SUR', 'CUNDINAMARCA', 'PENDIENTE', 18.0
    ]);

    DB.AddCase([
      3, 1, 2, 3200.00, 0.0, 15.50, 24.75, 125.75,
      SPSSDate(1990, 2, 14), SPSSDate(2021, 1, 10), SPSSDate(2024, 3, 31),
      SPSSDate(2024, 3, 31), SPSSDate(2024, 4, 30), SPSSDate(2024, 4, 1),
      SPSSDate(2024, 2, 1), SPSSDate(2024, 1, 15), 86399, 90061,
      SPSSDateTime(2024, 3, 31, 23, 59, 59), 60, SPSSDateTime(2024, 4, 1, 0, 0, 0),
      4, 3, 'CENTRO', 'VALLE DEL CAUCA', LongObs2, -5.0
    ]);

    DB.AddCase([
      4, 2, 5, 980.25, 0.15, 7.25, 12.0, 0.512,
      SPSSDate(1968, 7, 30), SPSSDate(2015, 11, 23), SPSSDate(2024, 4, 15),
      SPSSDate(2024, 4, 15), SPSSDate(2024, 5, 15), SPSSDate(2024, 4, 1),
      SPSSDate(2024, 3, 1), SPSSDate(2024, 2, 5), 0, 52245,
      SPSSDateTime(2024, 4, 15, 0, 0, 0), 3605, SPSSDateTime(2024, 4, 15, 0, 1, 0),
      5, 4, 'OESTE', 'BOLIVAR', 'SIN DATO', 999.0
    ]);

    DB.AddCase([
      5, 1, 6, 5400.75, 0.20, 22.00, 9.5, 8.4,
      SPSSDate(2001, 1, 1), SPSSDate(2022, 5, 2), SPSSDate(2024, 5, 20),
      SPSSDate(2024, 5, 20), SPSSDate(2024, 6, 20), SPSSDate(2024, 7, 1),
      SPSSDate(2024, 4, 1), SPSSDate(2024, 3, 11), 21910, 0,
      SPSSDateTime(2024, 5, 20, 6, 5, 10), 0, SPSSDateTime(2024, 5, 20, 6, 6, 0),
      6, 5, SPSSMiss, 'ATLANTICO', SPSSMiss, 15.3
    ]);

    DB.AddCase([
      6, 2, 3, 0.0, 0.025, 18.40, 15.3, 1.25,
      SPSSDate(1988, 12, 25), SPSSDate(2019, 9, 30), SPSSDate(2024, 6, 30),
      SPSSDate(2024, 6, 30), SPSSDate(2024, 7, 31), SPSSDate(2024, 7, 1),
      SPSSDate(2024, 5, 1), SPSSDate(2024, 4, 15), 43200, 86400,
      SPSSDateTime(2024, 6, 30, 12, 0, 0), 90061, SPSSDateTime(2024, 6, 30, 12, 1, 0),
      7, 6, 'X', 'SANTANDER', 'APROBADO', -20.0
    ]);

    DB.AddCase([
      7, 1, 1, 2100.00, 0.12, 11.10, 21.8, 42.3,
      SPSSDate(1979, 9, 9), SPSSDate(2017, 4, 17), SPSSDate(2024, 7, 4),
      SPSSDate(2024, 7, 4), SPSSDate(2024, 8, 5), SPSSDate(2024, 10, 1),
      SPSSDate(2024, 6, 1), SPSSDate(2024, 6, 10), 63930, 172800,
      SPSSDateTime(2024, 7, 4, 17, 45, 30), 120, SPSSDateTime(2024, 7, 4, 17, 46, 0),
      1, 7, 'NORTE', 'BOGOT'#$00C1' D.C.', LongObs3, 27.8
    ]);

    DB.AddCase([
      8, 2, 4, 1500.00, 0.08, 13.85, 6.75, 0.075,
      SPSSDate(1995, 4, 18), SPSSDate(2023, 2, 6), SPSSDate(2024, 8, 15),
      SPSSDate(2024, 8, 15), SPSSDate(2024, 9, 16), SPSSDate(2024, 10, 1),
      SPSSDate(2024, 7, 1), SPSSDate(2024, 7, 22), 72905, 3661,
      SPSSDateTime(2024, 8, 15, 20, 15, 5), 86399, SPSSDateTime(2024, 8, 15, 20, 16, 0),
      2, 8, 'SUR', 'SIN DATO', 'REVISAR', 12.1
    ]);

    DB.AddCase([
      9, 9, 0, 0.0, 0.0, 19.95, 14.0, 7.8,
      SPSSDate(1972, 6, 6), SPSSDate(2016, 8, 22), SPSSDate(2024, 9, 30),
      SPSSDate(2024, 9, 30), SPSSDate(2024, 10, 31), SPSSDate(2023, 10, 1),
      SPSSDate(2024, 8, 1), SPSSDate(2024, 9, 30), 40271, 604800,
      SPSSDateTime(2024, 9, 30, 11, 11, 11), 3661, SPSSDateTime(2024, 9, 30, 11, 12, 0),
      3, 9, 'CENTRO', SPSSMiss, '', 999.0
    ]);

    DB.AddCase([
      10, 2, 2, 2750.40, 0.30, 8.60, 11.25, 14.6,
      SPSSDate(1984, 10, 31), SPSSDate(2024, 1, 8), SPSSDate(2024, 12, 31),
      SPSSDate(2024, 12, 31), SPSSDate(2025, 1, 31), SPSSDate(2024, 1, 1),
      SPSSDate(2024, 9, 1), SPSSDate(2024, 12, 9), 52245, 90000,
      SPSSDateTime(2024, 12, 31, 14, 30, 45), 7200, SPSSDateTime(2024, 12, 31, 14, 31, 0),
      4, 12, 'OESTE', 'ANTIOQUIA', LongObs4, -5.0
    ]);

    DB.SaveToSav(DataFile);
    DB.SaveToRaw(RawDataFile, RawSyntaxFile);

    Writeln('Variables: ', DB.VariableCount);
    Writeln('Casos: ', DB.CaseCount);
    Writeln('SAV: ', DataFile);
    Writeln('RAW: ', RawDataFile);
    Writeln('SPS: ', RawSyntaxFile);
  finally
    DB.Free;
  end;
end.
