DATA LIST FILE='E:/Mis Documentos/Embarcadero/Studio/Projects/Opencode/Sapiem_SPSS/Example/Output/ejemplo_spss_raw.txt' FIXED RECORDS=1
 / idRegistro (F8) sexo (F1) estratoSocio (F1) ingresoMensual (COMMA12.2)
    descuentoComercial (DOT10.2) precioDolar (DOLLAR12.2) tasaInteres (PCT8.2)
    poblacionMillones (E12.3) fechaNacimiento (DATE11) fechaIngreso (ADATE10) fechaCorte (EDATE10)
    diaJuliano (JDATE7) fechaRevision (SDATE10) trimestreInforme (QYR8) mesInforme (MOYR8)
    semanaInforme (WKYR10) horaRegistro (TIME8) tiempoTranscurrido (DTIME20)
    fechaHoraRegistro (DATETIME20) duracionLlamada (MTIME8) marcaTiempoSistema (YMDHMS20)
    diaSemana (WKDAY10) mesCalendario (MONTH10) codigoZona (A8) departamento (A20)
    observaciones (A300) temperaturaPromedio (F8.1).
EXECUTE.
FORMAT ingresoMensual (COMMA12.2) descuentoComercial (DOT10.2) precioDolar (DOLLAR12.2)
    tasaInteres (PCT8.2) temperaturaPromedio (F8.1).
FILE LABEL 'Ejemplo SPSS - todos los formatos'.
VARIABLE WIDTH idRegistro (10) sexo (8) estratoSocio (8) ingresoMensual (8) descuentoComercial (10)
    precioDolar (8) tasaInteres (8) poblacionMillones (8) fechaNacimiento (8) fechaIngreso (8)
    fechaCorte (8) diaJuliano (8) fechaRevision (8) trimestreInforme (8) mesInforme (8)
    semanaInforme (8) horaRegistro (8) tiempoTranscurrido (8) fechaHoraRegistro (8)
    duracionLlamada (8) marcaTiempoSistema (8) diaSemana (8) mesCalendario (8) codigoZona (8)
    departamento (8) observaciones (8) temperaturaPromedio (8).
VARIABLE ALIGNMENT sexo (CENTER).
VARIABLE LABELS idRegistro 'Identificador del registro'.
VARIABLE LABELS sexo 'Sexo del encuestado'.
VARIABLE LABELS estratoSocio 'Estrato socioeconomico'.
VARIABLE LABELS ingresoMensual 'Ingreso mensual del hogar (COP)'.
VARIABLE LABELS descuentoComercial 'Descuento comercial aplicado'.
VARIABLE LABELS precioDolar 'Precio unitario en dolares'.
VARIABLE LABELS tasaInteres 'Tasa de interes efectiva anual (%)'.
VARIABLE LABELS poblacionMillones 'Poblacion total en millones'.
VARIABLE LABELS fechaNacimiento 'Año de nacimiento'.
VARIABLE LABELS fechaIngreso 'Fecha de ingreso'.
VARIABLE LABELS fechaCorte 'Fecha de corte'.
VARIABLE LABELS diaJuliano 'Dia juliano de corte'.
VARIABLE LABELS fechaRevision 'Fecha de revision'.
VARIABLE LABELS trimestreInforme 'Trimestre del informe'.
VARIABLE LABELS mesInforme 'Mes del informe'.
VARIABLE LABELS semanaInforme 'Semana del informe'.
VARIABLE LABELS horaRegistro 'Hora de registro'.
VARIABLE LABELS tiempoTranscurrido 'Tiempo transcurrido'.
VARIABLE LABELS fechaHoraRegistro 'Fecha y hora de registro'.
VARIABLE LABELS duracionLlamada 'Duracion de la llamada'.
VARIABLE LABELS marcaTiempoSistema 'Marca de tiempo del sistema'.
VARIABLE LABELS diaSemana 'Dia de la semana'.
VARIABLE LABELS mesCalendario 'Mes calendario'.
VARIABLE LABELS codigoZona 'Codigo de zona'.
VARIABLE LABELS departamento 'Departamento'.
VARIABLE LABELS observaciones 'Observaciones del seguimiento'.
VARIABLE LABELS temperaturaPromedio 'Temperatura promedio (C)'.
VALUE LABELS sexo 1 'Masculino' 2 'Femenino' 9 'No informa'.
VALUE LABELS estratoSocio 1 'Estrato 1' 2 'Estrato 2' 3 'Estrato 3' 4 'Estrato 4' 5 'Estrato 5'
    6 'Estrato 6'.
VALUE LABELS codigoZona 'NORTE' 'Zona norte' 'SUR' 'Zona sur' 'CENTRO' 'Zona centro'
    'OESTE' 'Zona oeste' 'X' 'No informa'.
VALUE LABELS departamento 'ANTIOQUIA' 'Antioquia' 'CUNDINAMARCA' 'Cundinamarca'
    'VALLE DEL CAUCA' 'Valle del Cauca' 'BOLIVAR' 'Bolivar' 'ATLANTICO' 'Atlantico'
    'SANTANDER' 'Santander' 'BOGOTÁ D.C.' 'Bogotá D.C.'.
VALUE LABELS observaciones 'PENDIENTE' 'Pendiente de revision' 'APROBADO' 'Aprobado sin hallazgos'
    'REVISAR' 'Requiere revision'.
MISSING VALUES sexo (9).
MISSING VALUES estratoSocio (0).
MISSING VALUES ingresoMensual (-1E15 THRU 0).
MISSING VALUES codigoZona ('X').
MISSING VALUES departamento ('SIN DATO').
MISSING VALUES observaciones ('SIN DATO').
MISSING VALUES temperaturaPromedio (-50 THRU -10, 999).
VARIABLE LEVEL idRegistro (SCALE).
VARIABLE LEVEL sexo (NOMINAL).
VARIABLE LEVEL estratoSocio (ORDINAL).
VARIABLE LEVEL ingresoMensual (SCALE).
VARIABLE LEVEL descuentoComercial (SCALE).
VARIABLE LEVEL precioDolar (SCALE).
VARIABLE LEVEL tasaInteres (SCALE).
VARIABLE LEVEL poblacionMillones (SCALE).
VARIABLE LEVEL fechaNacimiento (SCALE).
VARIABLE LEVEL fechaIngreso (SCALE).
VARIABLE LEVEL fechaCorte (SCALE).
VARIABLE LEVEL diaJuliano (SCALE).
VARIABLE LEVEL fechaRevision (SCALE).
VARIABLE LEVEL trimestreInforme (SCALE).
VARIABLE LEVEL mesInforme (SCALE).
VARIABLE LEVEL semanaInforme (SCALE).
VARIABLE LEVEL horaRegistro (SCALE).
VARIABLE LEVEL tiempoTranscurrido (SCALE).
VARIABLE LEVEL fechaHoraRegistro (SCALE).
VARIABLE LEVEL duracionLlamada (SCALE).
VARIABLE LEVEL marcaTiempoSistema (SCALE).
VARIABLE LEVEL diaSemana (NOMINAL).
VARIABLE LEVEL mesCalendario (NOMINAL).
VARIABLE LEVEL codigoZona (NOMINAL).
VARIABLE LEVEL departamento (NOMINAL).
VARIABLE LEVEL observaciones (NOMINAL).
VARIABLE LEVEL temperaturaPromedio (SCALE).
