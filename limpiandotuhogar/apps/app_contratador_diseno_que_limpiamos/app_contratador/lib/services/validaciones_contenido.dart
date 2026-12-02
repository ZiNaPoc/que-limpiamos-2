import 'api_client.dart';

// DEFINE LOS LIMITES DE TEXTO Y ARCHIVOS PERMITIDOS EN LOS REPORTES
const int kMaxComentario = 500;
const int kMaxFotos = 5;
const int kMaxBytesPorFoto = 8000000;
const int kMaxBytesTotales = 16000000;

//VERIFICA QUE SE ESTE LLENANDO DE FORMA COMPLETA Y VERIDICA LA RESENA
String? validarResena({required int puntuacion, String? comentario}) {
  if (puntuacion < 1 || puntuacion > 5) return 'Elige de 1 a 5 escobas.';
  final texto = (comentario ?? '').trim();
  if (texto.runes.length > kMaxComentario) {
    return 'El comentario admite como máximo $kMaxComentario caracteres.';
  }
  return null;
}

//DETECTA EL FORMATO DEL ARCHIVO LEYENDOLO POR DENTRO E IDENTIFICANDO SUS PATRONES REGULARES
//REGRESA LA EXTENSION DETECTADA O NULL SI NO ENCUENTRA NINGUNA
String? extensionReal(List<int> b) {
  if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) {
    return 'jpg';
  }
  if (b.length >= 8 &&
      b[0] == 0x89 &&
      b[1] == 0x50 &&
      b[2] == 0x4E &&
      b[3] == 0x47 &&
      b[4] == 0x0D &&
      b[5] == 0x0A &&
      b[6] == 0x1A &&
      b[7] == 0x0A) {
    return 'png';
  }
  if (b.length >= 12 &&
      String.fromCharCodes(b.sublist(0, 4)) == 'RIFF' &&
      String.fromCharCodes(b.sublist(8, 12)) == 'WEBP') {
    return 'webp';
  }
  return null;
}

//REVISA CADA UNA DE LAS FOTOS SUBIDAS
String? validarFotos(List<List<int>> fotos) {
  
//QUE ESTE EN EL RANGO PERMITIDO
  if (fotos.length > kMaxFotos) {
    return 'Puedes adjuntar como máximo $kMaxFotos fotografías.';
  }
  var total = 0;
  for (final f in fotos) {

//REVISA QUE LAS FOTOS NO ESTEN VACIAS POR DENTRO
    if (f.isEmpty) return 'Una de las fotografías está vacía.';

//REVISA QUE LAS FOTOS NO PESEN MAS DE LO ESPECIFICADO
    if (f.length > kMaxBytesPorFoto) return 'Cada fotografía puede pesar como máximo 8 MB.';
    
//REVISA QUE SEA UNA EXTENSION PERMITIDA
    if (extensionReal(f) == null) return 'Solo se admiten fotografías JPEG, PNG o WebP.';
    total += f.length;
  }
  if (total > kMaxBytesTotales)
    return 'Las fotografías pueden sumar como máximo 16 MB.';
  return null;
}

//CONVIERTE EL TAMANO DEL ARCHIVO A BYTES
String megas(int bytes) => '${(bytes / 1000000).toStringAsFixed(1)} MB';

//CONVIERTE LOS MENSAJES DE BACKEND EN MENSAJES MAS COMUNES PUES
String mensajeDeError(Object error) {
  if (error is! ApiException) {
    return 'Ocurrió un error inesperado. Intenta de nuevo.';
  }
  switch (error.codigo) {
    case 'RESENA_DUPLICADA':
      return 'Ya calificaste este servicio.';
    case 'PLAZO_VENCIDO':
      return 'El plazo para calificar (7 días desde que terminó el servicio) ya venció.';
    case 'SERVICIO_NO_FINALIZADO':
      return 'Solo puedes calificar un servicio finalizado.';
    case 'NO_ES_PARTE':
      return 'Este servicio no es tuyo.';
    case 'REPORTE_ANTES_DE_HORA':
      return 'Podrás reportar a partir de la hora programada del servicio.';
    case 'SIN_CONTRAPARTE':
      return 'El servicio todavía no tiene a quién reportar.';
    case 'DEMASIADAS_FOTOS':
    case 'FOTO_DEMASIADO_GRANDE':
    case 'REPORTE_DEMASIADO_GRANDE':
    case 'TIPO_NO_PERMITIDO':
    case 'EXTENSION_NO_COINCIDE':
    case 'TIPO_NO_COINCIDE':
    case 'ARCHIVO_DANADO':
      return error.message;
    case 'SESION_EXPIRADA':
    case 'TOKEN_INVALIDO':
    case 'NO_AUTENTICADO':
      return 'Tu sesión terminó. Vuelve a iniciar sesión.';
  }

//USA EL HTTP CUANDO NO HAY UN MENSAJE PREDETERMINADO
  if (error.statusCode == 403) return 'No tienes permiso para ver esta información.';
  if (error.statusCode == 404) return 'No encontramos esa información.';
  return error.message;
}
