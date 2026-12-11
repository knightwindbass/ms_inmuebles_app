/// Modelos de datos para el Reporte de Inmuebles Vendidos / Compraventas (/reportes/ventas).
class ReporteVentasResponse {
  final VentaResumenModel resumen;
  final List<VentaInmuebleModel> ventas;

  ReporteVentasResponse({
    required this.resumen,
    required this.ventas,
  });

  factory ReporteVentasResponse.fromJson(Map<String, dynamic> json) {
    final resumenMap = json['resumen'] is Map<String, dynamic>
        ? json['resumen'] as Map<String, dynamic>
        : (json['resumen'] is Map ? Map<String, dynamic>.from(json['resumen'] as Map) : <String, dynamic>{});

    final rawVentas = (json['ventas'] is List) ? json['ventas'] as List<dynamic> : <dynamic>[];
    final parsedVentas = rawVentas
        .whereType<Map>()
        .map((e) => VentaInmuebleModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return ReporteVentasResponse(
      resumen: VentaResumenModel.fromJson(resumenMap),
      ventas: parsedVentas,
    );
  }
}

class VentaResumenModel {
  final double totalVentasUsd;
  final int totalTransacciones;
  final int totalUnidadesFisicasVendidas;
  final double totalM2Vendidos;
  final double totalM2Bodega;
  final double totalM2Patio;
  final double precioPromedioM2;
  final double ticketPromedio;

  VentaResumenModel({
    this.totalVentasUsd = 0.0,
    this.totalTransacciones = 0,
    this.totalUnidadesFisicasVendidas = 0,
    this.totalM2Vendidos = 0.0,
    this.totalM2Bodega = 0.0,
    this.totalM2Patio = 0.0,
    this.precioPromedioM2 = 0.0,
    this.ticketPromedio = 0.0,
  });

  factory VentaResumenModel.fromJson(Map<String, dynamic> json) {
    return VentaResumenModel(
      totalVentasUsd: _toDouble(json['total_ventas_usd']),
      totalTransacciones: _toInt(json['total_transacciones']),
      totalUnidadesFisicasVendidas: _toInt(json['total_unidades_fisicas_vendidas'] ?? json['total_inmuebles_vendidos']),
      totalM2Vendidos: _toDouble(json['total_m2_vendidos']),
      totalM2Bodega: _toDouble(json['total_m2_bodega']),
      totalM2Patio: _toDouble(json['total_m2_patio']),
      precioPromedioM2: _toDouble(json['precio_promedio_m2']),
      ticketPromedio: _toDouble(json['ticket_promedio']),
    );
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}

class VentaUnidadItem {
  final int id;
  final String nombre;
  final String tipo;
  final double metraje;
  final String estado;

  VentaUnidadItem({
    required this.id,
    required this.nombre,
    this.tipo = 'Bodega',
    this.metraje = 0.0,
    this.estado = 'Vendido',
  });

  factory VentaUnidadItem.fromJson(Map<String, dynamic> json) {
    return VentaUnidadItem(
      id: VentaResumenModel._toInt(json['id']),
      nombre: json['nombre']?.toString() ?? 'Unidad #${json['id'] ?? ''}',
      tipo: json['tipo']?.toString() ?? 'Bodega',
      metraje: VentaResumenModel._toDouble(json['metraje']),
      estado: json['estado']?.toString() ?? 'Vendido',
    );
  }
}

class VentaInmuebleModel {
  final int id;
  final int inmuebleId;
  final String inmuebleNombre;
  final String tituloOperacion;
  final String inmuebleTipo;
  final String? inmueblePropietario;
  final String? inmuebleDireccion;
  final String? inmuebleCiudad;
  final bool esVentaBloque;
  final String? sectorGrupo;
  final int cantidadUnidades;
  final List<VentaUnidadItem> unidadesDetalle;
  final String compradorNombre;
  final String? compradorIdentificacion;
  final String? formaPago;
  final String fechaVenta;
  final double precioVenta;
  final double superficieTotal;
  final double areaBodegaM2;
  final double areaPatioM2;
  final double precioM2;
  final String? escrituraNumero;
  final String? notaria;
  final String? inscripcionRegistro;
  final String? observaciones;

  String get displayNombre => tituloOperacion;

  VentaInmuebleModel({
    required this.id,
    required this.inmuebleId,
    required this.inmuebleNombre,
    String? tituloOperacion,
    this.inmuebleTipo = 'Bodega',
    this.inmueblePropietario,
    this.inmuebleDireccion,
    this.inmuebleCiudad,
    this.esVentaBloque = false,
    this.sectorGrupo,
    this.cantidadUnidades = 1,
    this.unidadesDetalle = const [],
    required this.compradorNombre,
    this.compradorIdentificacion,
    this.formaPago,
    required this.fechaVenta,
    required this.precioVenta,
    this.superficieTotal = 0.0,
    this.areaBodegaM2 = 0.0,
    this.areaPatioM2 = 0.0,
    this.precioM2 = 0.0,
    this.escrituraNumero,
    this.notaria,
    this.inscripcionRegistro,
    this.observaciones,
  }) : tituloOperacion = (tituloOperacion != null && tituloOperacion.trim().isNotEmpty)
            ? tituloOperacion.trim()
            : inmuebleNombre;

  factory VentaInmuebleModel.fromJson(Map<String, dynamic> json) {
    final esBloque = json['es_venta_bloque'] == true ||
        json['es_venta_bloque'] == 1 ||
        json['es_venta_bloque']?.toString() == '1';

    final sector = json['sector_grupo']?.toString();
    final rawNombre = json['inmueble_nombre']?.toString() ?? 'Inmueble #${json['inmueble_id'] ?? ''}';
    final cantUnidades = _toInt(json['cantidad_unidades'] ?? 1).clamp(1, 9999);

    final rawTitulo = json['titulo_operacion']?.toString().trim();
    String resolvedTitulo;
    if (rawTitulo != null && rawTitulo.isNotEmpty) {
      resolvedTitulo = rawTitulo;
    } else if (esBloque && sector != null && sector.trim().isNotEmpty) {
      resolvedTitulo = sector.trim();
    } else if (esBloque) {
      resolvedTitulo = 'Venta en Bloque ($cantUnidades unidades)';
    } else {
      resolvedTitulo = rawNombre;
    }

    final rawUnidades = json['unidades_detalle'];
    final parsedUnidades = (rawUnidades is List)
        ? rawUnidades
            .whereType<Map>()
            .map((e) => VentaUnidadItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <VentaUnidadItem>[];

    return VentaInmuebleModel(
      id: _toInt(json['id']),
      inmuebleId: _toInt(json['inmueble_id']),
      inmuebleNombre: rawNombre,
      tituloOperacion: resolvedTitulo,
      inmuebleTipo: json['inmueble_tipo']?.toString() ?? 'Bodega',
      inmueblePropietario: json['inmueble_propietario']?.toString(),
      inmuebleDireccion: json['inmueble_direccion']?.toString(),
      inmuebleCiudad: json['inmueble_ciudad']?.toString(),
      esVentaBloque: esBloque,
      sectorGrupo: sector,
      cantidadUnidades: parsedUnidades.isNotEmpty ? parsedUnidades.length : cantUnidades,
      unidadesDetalle: parsedUnidades,
      compradorNombre: json['comprador_nombre']?.toString() ?? 'Comprador no registrado',
      compradorIdentificacion: json['comprador_identificacion']?.toString(),
      formaPago: json['forma_pago']?.toString(),
      fechaVenta: json['fecha_venta']?.toString() ?? '',
      precioVenta: _toDouble(json['precio_venta']),
      superficieTotal: _toDouble(json['superficie_total_calculada'] ?? json['metraje_total_m2'] ?? json['inmueble_metraje']),
      areaBodegaM2: _toDouble(json['area_bodega_m2']),
      areaPatioM2: _toDouble(json['area_patio_m2']),
      precioM2: _toDouble(json['precio_m2']),
      escrituraNumero: json['escritura_numero']?.toString(),
      notaria: json['notaria']?.toString(),
      inscripcionRegistro: json['inscripcion_registro']?.toString(),
      observaciones: json['observaciones']?.toString(),
    );
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
