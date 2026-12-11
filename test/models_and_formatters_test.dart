import 'package:flutter_test/flutter_test.dart';
import 'package:ms_inmuebles_app/core/constants/api_constants.dart';
import 'package:ms_inmuebles_app/core/theme/app_theme.dart';
import 'package:ms_inmuebles_app/core/utils/formatters.dart';
import 'package:ms_inmuebles_app/data/models/dashboard_kpi_model.dart';
import 'package:ms_inmuebles_app/data/models/pareto_model.dart';
import 'package:ms_inmuebles_app/data/models/contrato_model.dart';
import 'package:ms_inmuebles_app/data/models/inquilino_model.dart';
import 'package:ms_inmuebles_app/data/models/tenant_perfil_model.dart';
import 'package:ms_inmuebles_app/data/models/inmueble_model.dart';
import 'package:ms_inmuebles_app/data/models/deuda_inmobiliaria_model.dart';
import 'package:ms_inmuebles_app/data/models/venta_inmueble_model.dart';
import 'package:ms_inmuebles_app/data/repositories/inmuebles_repository.dart';
import 'package:ms_inmuebles_app/data/repositories/contratos_repository.dart';
import 'package:ms_inmuebles_app/data/repositories/dashboard_repository.dart';
import 'package:ms_inmuebles_app/logic/dashboard_provider.dart';
import 'package:ms_inmuebles_app/logic/contratos_provider.dart';
import 'package:ms_inmuebles_app/logic/inmuebles_provider.dart';
import 'package:ms_inmuebles_app/presentation/screens/setup/qr_scanner_screen.dart';

void main() {
  group('Pruebas de Formateadores', () {
    test('Formateo de moneda básico y nulo', () {
      expect(AppFormatters.currency(1500.5), equals('\$1,500.50'));
      expect(AppFormatters.currency(null), equals('\$0.00'));
    });

    test('Formateo de porcentajes', () {
      expect(AppFormatters.percentage(85.5), equals('85.5%'));
      expect(AppFormatters.percentage(null), equals('0%'));
    });

    test('Formateo inteligente de metraje (área m²)', () {
      expect(AppFormatters.area(1500000), equals('1.50 M m²'));
      expect(AppFormatters.area(2000000), equals('2 M m²'));
      expect(AppFormatters.area(150.5), equals('150.5 m²'));
      expect(AppFormatters.area(null), equals(''));
    });
  });

  group('Pruebas de Deserialización de Modelos JSON', () {
    test('DashboardKpiModel parsea exactamente la respuesta del backend', () {
      final jsonSample = {
        "inmuebles": {
          "total": 143
        },
        "jerarquia": {
          "princ_activas": 6,
          "princ_inactivas": 13,
          "sub_activas": 124,
          "sub_inactivas": 0
        },
        "tasa_ocupacion": 79.5,
        "ingresos_mensuales_proyectados": 24500.0,
        "distribucion_tipos_estado": [
          {"tipo": "Bodega", "estado": "rentado", "cantidad": "106"},
          {"tipo": "Bodega", "estado": "disponible", "cantidad": "6"},
          {"tipo": "Oficina", "estado": "rentado", "cantidad": "8"}
        ]
      };

      final model = DashboardKpiModel.fromJson(jsonSample);

      expect(model.inmuebles.total, equals(143));
      expect(model.jerarquia.princActivas, equals(6));
      expect(model.jerarquia.princInactivas, equals(13));
      expect(model.jerarquia.subActivas, equals(124));
      expect(model.jerarquia.subInactivas, equals(0));

      expect(model.distribucionTiposEstado.length, equals(5));
      expect(model.distribucionTiposEstado[0].tipo, equals('Edificio'));
      expect(model.distribucionTiposEstado[1].tipo, equals('Bodega'));
      expect(model.distribucionTiposEstado[1].ocupadas, equals(106));
    });

    test('ContratoModel calcula correctamente MRR mensual y normalización anual', () {
      final contratoMensual = ContratoModel.fromJson({
        "id": "10",
        "numero_contrato": "REF-2025-A",
        "fecha_inicio": "2025-01-01",
        "fecha_fin": "2026-01-01",
        "valor_pactado": "2500.00",
        "frecuencia_pago": "mensual",
        "estado": "vigente",
        "inquilino": "Juan Perez",
        "inmueble_nombre": "Bodega M2",
        "metraje": "350.50",
        "propietario": "Rosenheimer S.A."
      });

      final contratoAnual = ContratoModel.fromJson({
        "id": "11",
        "numero_contrato": "REF-2025-B",
        "fecha_inicio": "2025-01-01",
        "fecha_fin": "2026-01-01",
        "valor_pactado": "24000.00",
        "frecuencia_pago": "anual",
        "estado": "vigente",
        "inquilino": "Empresa Grande",
      });

      expect(contratoMensual.valorMensualizado, equals(2500.0));
      expect(contratoAnual.valorMensualizado, equals(2000.0));
      expect(contratoMensual.nombresInquilino, equals('Juan Perez'));
      expect(contratoMensual.inmuebleNombre, equals('Bodega M2'));
    });

    test('ContratoModel agrupa correctamente contratos por ID consolidando montos y múltiples inmuebles', () {
      final rawList = [
        ContratoModel.fromJson({
          "id": "15",
          "numero_contrato": "CTR-BODEGAS-01",
          "fecha_inicio": "2025-01-01",
          "fecha_fin": "2026-01-01",
          "valor_pactado": "500.00",
          "frecuencia_pago": "mensual",
          "estado": "vigente",
          "inquilino": "Logística Global S.A.",
          "inmueble_nombre": "Bodega 101",
          "metraje": "200.00",
          "propietario": "Rosenheimer S.A."
        }),
        ContratoModel.fromJson({
          "id": "15",
          "numero_contrato": "CTR-BODEGAS-01",
          "fecha_inicio": "2025-01-01",
          "fecha_fin": "2026-01-01",
          "valor_pactado": "700.00",
          "frecuencia_pago": "mensual",
          "estado": "vigente",
          "inquilino": "Logística Global S.A.",
          "inmueble_nombre": "Bodega 102",
          "metraje": "300.00",
          "propietario": "Rosenheimer S.A."
        }),
        ContratoModel.fromJson({
          "id": "16",
          "numero_contrato": "CTR-LOCAL-02",
          "fecha_inicio": "2025-02-01",
          "fecha_fin": "2026-02-01",
          "valor_pactado": "400.00",
          "frecuencia_pago": "mensual",
          "estado": "vigente",
          "inquilino": "Cafetería Express",
          "inmueble_nombre": "Local Comercial 1",
          "metraje": "45.00"
        }),
      ];

      final grouped = ContratoModel.groupContratos(rawList);

      // Debe haber exactamente 2 contratos únicos (ID 15 y ID 16)
      expect(grouped.length, equals(2));

      // Contrato ID 15 consolidado
      final c15 = grouped.firstWhere((c) => c.id == 15);
      expect(c15.numeroContrato, equals('CTR-BODEGAS-01'));
      expect(c15.nombresInquilino, equals('Logística Global S.A.'));
      // Monto acumulado de las 2 bodegas: 500 + 700 = 1200
      expect(c15.valorPactado, equals(1200.0));
      // Metraje acumulado: 200 + 300 = 500
      expect(c15.totalMetraje, equals(500.0));
      // Inmuebles asociados
      expect(c15.tieneMultiplesInmuebles, isTrue);
      expect(c15.cantidadInmuebles, equals(2));
      expect(c15.inmueblesAsociados[0].nombre, equals('Bodega 101'));
      expect(c15.inmueblesAsociados[0].valor, equals(500.0));
      expect(c15.inmueblesAsociados[1].nombre, equals('Bodega 102'));
      expect(c15.inmueblesAsociados[1].valor, equals(700.0));
      expect(c15.resumenInmuebles, contains('Bodega 101'));
      expect(c15.resumenInmuebles, contains('Bodega 102'));

      // Contrato ID 16 individual
      final c16 = grouped.firstWhere((c) => c.id == 16);
      expect(c16.valorPactado, equals(400.0));
      expect(c16.cantidadInmuebles, equals(1));
      expect(c16.tieneMultiplesInmuebles, isFalse);

      // Verificación de conteo de contratos vigentes
      final vigentes = grouped.where((c) => c.isVigente).length;
      expect(vigentes, equals(2)); // 2 contratos vigentes reales, no 3 filas
    });

    test('InquilinoModel calcula estado activo según contratos vigentes', () {
      final inquilinoActivo = InquilinoModel.fromJson({
        "id": 1,
        "identificacion": "1712345678",
        "nombres_razon_social": "Carlos Mendoza",
        "contratos_vigentes": 2
      });

      expect(inquilinoActivo.isActivo, isTrue);
    });

    test(r'QrCredentialsResult parsea correctamente la tarjeta QR con separador -$-', () {
      const qrRaw = r'https://api.metasociedad.com/wp-json/msinm/v1/ -$- VBamcjz4FfHBxxAFq2HqNYWBTu2piIoNBZDoHfXY -$- MS-001';
      final credentials = QrCredentialsResult.parse(qrRaw);

      expect(credentials, isNotNull);
      expect(credentials!.apiUrl, equals('https://api.metasociedad.com/wp-json/msinm/v1/'));
      expect(credentials.apiKey, equals('VBamcjz4FfHBxxAFq2HqNYWBTu2piIoNBZDoHfXY'));
      expect(credentials.tenantId, equals('MS-001'));
    });

    test('TenantPerfilModel parsea correctamente la respuesta de branding (/tenant/perfil)', () {
      final jsonSample = {
        "tenant_id": "ESLIVE_SA",
        "identificador": "Empresa Eslive Inmobiliaria",
        "app_banner": "https://conector-cliente.com/wp-content/uploads/2026/10/banner-hero.jpg"
      };

      final perfil = TenantPerfilModel.fromJson(jsonSample);

      expect(perfil.tenantId, equals('ESLIVE_SA'));
      expect(perfil.identificador, equals('Empresa Eslive Inmobiliaria'));
      expect(perfil.appBanner, equals('https://conector-cliente.com/wp-content/uploads/2026/10/banner-hero.jpg'));
    });

    test('InquilinoModel parsea logo corporativo del cliente', () {
      final jsonClient = {
        "id": "5",
        "tenant_id": "EMPRESA_SA",
        "identificacion": "0999999999",
        "nombres_razon_social": "Rosenheimer S.A.",
        "email": "contacto@rosenheimer.com",
        "telefono": "0987654321",
        "direccion": "Av. Principal 123",
        "logo": "https://tu-servidor.com/wp-content/uploads/2026/09/logo-rosenheimer.png",
        "contratos_vigentes": "2"
      };

      final inq = InquilinoModel.fromJson(jsonClient);

      expect(inq.id, equals(5));
      expect(inq.nombresRazonSocial, equals('Rosenheimer S.A.'));
      expect(inq.logo, equals('https://tu-servidor.com/wp-content/uploads/2026/09/logo-rosenheimer.png'));
      expect(inq.isActivo, isTrue);
    });

    test('DashboardKpiModel no tiene valores falsos hardcodeados por defecto', () {
      final emptyModel = DashboardKpiModel(
        inmuebles: InmueblesDesglose(),
        jerarquia: JerarquiaDesglose(),
        tasaOcupacion: 0.0,
        ingresosMensualesProyectados: 0.0,
        distribucionTiposEstado: [],
      );

      expect(emptyModel.displayRentaMensual, equals(0.0));
      expect(emptyModel.displayTasaOcupacion, equals(0.0));
      expect(emptyModel.displayAreaTotal, equals(0.0));
      expect(emptyModel.displayAreaOcupada, equals(0.0));
      expect(emptyModel.displayAreaVacante, equals(0.0));
      expect(emptyModel.displayRentaPromedioM2, equals(0.0));
      expect(emptyModel.displayRentaPotencial, equals(0.0));
      expect(emptyModel.displayTendenciaRentaMensual, isNull);
      expect(emptyModel.displayTendenciaRentaPromedio, isNull);
      expect(emptyModel.displayTendenciaRentaPotencial, isNull);
    });

    test('Cálculo de métricas de portafolio inmobiliario respeta fórmulas reales', () {
      const areaRentable = 10000.0;
      const areaRentada = 8000.0;
      const rentaMensual = 40000.0;

      // 1. Tasa Ocupación m² = (m² rentados / m² rentables) * 100
      const tasaOcupacion = (areaRentada / areaRentable) * 100;
      expect(tasaOcupacion, equals(80.0));

      // 2. Área Vacante = Área rentable - Área rentada
      const areaVacante = areaRentable - areaRentada;
      expect(areaVacante, equals(2000.0));

      // 3. Renta promedio por m² = Renta mensual / Área rentada
      const rentaPromedioM2 = rentaMensual / areaRentada;
      expect(rentaPromedioM2, equals(5.0));

      // 4. Renta potencial (100%) = Renta promedio por m² * Área total rentable
      const rentaPotencial = rentaPromedioM2 * areaRentable;
      expect(rentaPotencial, equals(50000.0));

      // 5. Upside = Renta potencial - Renta mensual
      const upside = rentaPotencial - rentaMensual;
      expect(upside, equals(10000.0));

      final model = DashboardKpiModel(
        inmuebles: InmueblesDesglose(),
        jerarquia: JerarquiaDesglose(),
        tasaOcupacion: tasaOcupacion,
        ingresosMensualesProyectados: rentaMensual,
        distribucionTiposEstado: [],
        areaTotalRentable: areaRentable,
        areaOcupada: areaRentada,
        areaVacante: areaVacante,
        rentaPromedioM2: rentaPromedioM2,
        rentaPotencialTotal: rentaPotencial,
      );

      expect(model.displayTasaOcupacion, equals(80.0));
      expect(model.displayAreaTotal, equals(10000.0));
      expect(model.displayAreaOcupada, equals(8000.0));
      expect(model.displayAreaVacante, equals(2000.0));
      expect(model.displayRentaPromedioM2, equals(5.0));
      expect(model.displayRentaPotencial, equals(50000.0));
    });

    test('DashboardKpiModel deserializa correctamente rentabilidad_ubicacion', () {
      final jsonSample = {
        "inmuebles": {"total": 117},
        "jerarquia": {"princ_activas": 2, "princ_inactivas": 0, "sub_activas": 115, "sub_inactivas": 0},
        "tasa_ocupacion": 100.0,
        "ingresos_mensuales_proyectados": 283000.0,
        "distribucion_tipos_estado": [],
        "rentabilidad_ubicacion": [
          {
            "ubicacion": "Parque Industrial Norte",
            "cantidad": "106",
            "promedio": "1113.20",
            "promedio_m2": "4.85"
          },
          {
            "ubicacion": "Av. República y Amazonas",
            "cantidad": "11",
            "promedio": "15000.00",
            "promedio_m2": "12.50",
            "total": "165000.00"
          }
        ]
      };

      final model = DashboardKpiModel.fromJson(jsonSample);

      expect(model.rentabilidadUbicacion.length, equals(2));
      expect(model.rentabilidadUbicacion[0].ubicacion, equals('Parque Industrial Norte'));
      expect(model.rentabilidadUbicacion[0].cantidad, equals(106));
      expect(model.rentabilidadUbicacion[0].promedio, equals(1113.20));
      expect(model.rentabilidadUbicacion[0].total, closeTo(117999.20, 0.01));
      expect(model.rentabilidadUbicacion[0].promedioM2, equals(4.85));

      expect(model.rentabilidadUbicacion[1].ubicacion, equals('Av. República y Amazonas'));
      expect(model.rentabilidadUbicacion[1].cantidad, equals(11));
      expect(model.rentabilidadUbicacion[1].promedio, equals(15000.00));
      expect(model.rentabilidadUbicacion[1].total, equals(165000.00));
      expect(model.rentabilidadUbicacion[1].promedioM2, equals(12.50));
    });

    test('ContratoModel mergeWith preserva el canon exacto sin triplicarlo al consultar detalle o unir filas', () {
      final itemPrincipal = ContratoModel(
        id: 1789754440,
        numeroContrato: 'C-1789754440',
        fechaInicio: '2025-01-01',
        fechaFin: '2026-01-01',
        valorPactado: 25122.10,
        nombresInquilino: 'DinatekPower S.A.',
        inmueblesAsociados: [
          ContratoInmuebleInfo(
            nombre: 'Multiparque – Taller / Oficina Dinatek',
            valor: 25122.10,
            metraje: 5024.52,
          ),
        ],
      );

      final filaSecundaria = ContratoModel(
        id: 1789754440,
        numeroContrato: 'C-1789754440',
        fechaInicio: '2025-01-01',
        fechaFin: '2026-01-01',
        valorPactado: 25122.10, // En JOIN de BD se repite el canon del contrato
        nombresInquilino: 'DinatekPower S.A.',
        inmueblesAsociados: [
          ContratoInmuebleInfo(
            nombre: 'Multiparque – Bodega 01',
            valor: 0.0,
            metraje: 0.0,
          ),
        ],
      );

      // Primer merge: agrupa las dos propiedades
      final consolidado = itemPrincipal.mergeWith(filaSecundaria);
      expect(consolidado.inmueblesAsociados.length, equals(2));
      // El canon NO debe ser 50,244.20, debe mantenerse en 25,122.10
      expect(consolidado.valorPactado, equals(25122.10));

      // Segundo merge simulado (ej. getDetalle remoto)
      final conDetalleRemoto = consolidado.mergeWith(itemPrincipal);
      expect(conDetalleRemoto.inmueblesAsociados.length, equals(2));
      // El canon NO debe triplicarse a 75,366.30
      expect(conDetalleRemoto.valorPactado, equals(25122.10));
    });

    test('InmueblesProvider calcula correctamente métricas de auditoría en portafolio y filtros', () async {
      final fakeData = [
        // Complejo matriz (id 1)
        InmuebleModel(
          id: 1,
          nombre: 'Multiparque Matriz',
          tipo: 'Edificio',
          estado: 'rentado',
          metraje: 15000.0,
          valorRentaBase: 75000.0,
        ),
        // Sub-unidad 1 (rentada)
        InmuebleModel(
          id: 2,
          propiedadPadreId: 1,
          nombre: 'Bodega 1',
          tipo: 'Bodega',
          estado: 'rentado',
          metraje: 5000.0,
          valorRentaBase: 25000.0,
        ),
        // Sub-unidad 2 (disponible)
        InmuebleModel(
          id: 3,
          propiedadPadreId: 1,
          nombre: 'Bodega 2',
          tipo: 'Bodega',
          estado: 'disponible',
          metraje: 10000.0,
          valorRentaBase: 50000.0,
        ),
      ];

      final repo = _FakeInmueblesRepository(fakeData);
      final provider = InmueblesProvider(repo);
      await provider.fetchInmuebles();

      // En modo sin filtros, totalAreaAudit y totalRentaRentados excluyen matrices para evitar duplicar
      expect(provider.topLevelInmuebles.length, equals(1));
      expect(provider.totalRentados, equals(1)); // Solo Bodega 1 leasable
      expect(provider.totalDisponibles, equals(1)); // Bodega 2 leasable
      expect(provider.totalAreaAudit, equals(15000.0)); // 5000 + 10000 (excluye id 1 que es padre)
      expect(provider.totalAreaFilasBrutas, equals(30000.0)); // 15000 + 5000 + 10000
      expect(provider.totalRentaRentados, equals(25000.0)); // Solo unidades leasables (no duplica matriz de 75000)
      expect(provider.totalRentaFilasBrutas, equals(100000.0)); // Bruto en filas: 75000 + 25000
      expect(provider.totalRentaBasePortafolio, equals(75000.0)); // 25000 + 50000
    });

    test('ContratoModel agrupa múltiples bodegas con el mismo canon sin ignorarlas y reconoce estado activo/vigente', () {
      final item1 = ContratoModel(
        id: 99,
        numeroContrato: 'CTR-SAME-PRICE',
        fechaInicio: '2025-01-01',
        fechaFin: '2026-01-01',
        valorPactado: 500.0,
        estado: 'activo',
        nombresInquilino: 'Comercial ABC',
        inmueblesAsociados: [
          ContratoInmuebleInfo(inmuebleId: 101, nombre: 'Bodega Norte 1', valor: 500.0, metraje: 100.0),
        ],
      );

      final item2 = ContratoModel(
        id: 99,
        numeroContrato: 'CTR-SAME-PRICE',
        fechaInicio: '2025-01-01',
        fechaFin: '2026-01-01',
        valorPactado: 500.0, // Mismo valor que item1
        estado: 'vigente',
        nombresInquilino: 'Comercial ABC',
        inmueblesAsociados: [
          ContratoInmuebleInfo(inmuebleId: 102, nombre: 'Bodega Norte 2', valor: 500.0, metraje: 100.0),
        ],
      );

      final consolidado = item1.mergeWith(item2);
      expect(consolidado.isVigente, isTrue);
      expect(consolidado.cantidadInmuebles, equals(2));
      // Debe sumar 500 + 500 = 1000
      expect(consolidado.valorPactado, equals(1000.0));
      expect(consolidado.totalMetraje, equals(200.0));
    });

    test('ContratoModel parsea inquilino_id y permite consolidar contratos por inquilino', () {
      final jsonContrato1 = {
        'id': '101',
        'numero_contrato': 'CTR-INQ-1',
        'inquilino_id': '45',
        'inquilino': 'Distribuidora Global S.A.',
        'identificacion': '0999999999001',
        'inmueble_nombre': 'Bodega Central',
        'valor_pactado': '3200.00',
        'frecuencia_pago': 'mensual',
        'estado': 'vigente',
        'metraje': '500.0',
        'fecha_inicio': '2025-01-01',
        'fecha_fin': '2026-01-01',
      };

      final jsonContrato2 = {
        'id': '102',
        'numero_contrato': 'CTR-INQ-2',
        'inquilino_id': '45',
        'inquilino': 'Distribuidora Global S.A.',
        'identificacion': '0999999999001',
        'inmueble_nombre': 'Oficina 301',
        'valor_pactado': '800.00',
        'frecuencia_pago': 'mensual',
        'estado': 'vigente',
        'metraje': '80.0',
        'fecha_inicio': '2025-01-01',
        'fecha_fin': '2026-01-01',
      };

      final c1 = ContratoModel.fromJson(jsonContrato1);
      final c2 = ContratoModel.fromJson(jsonContrato2);

      expect(c1.inquilinoId, equals(45));
      expect(c2.inquilinoId, equals(45));

      final inquilino = InquilinoModel(
        id: 45,
        identificacion: '0999999999001',
        nombresRazonSocial: 'Distribuidora Global S.A.',
        contratosVigentes: 2,
      );

      final listaContratos = [c1, c2];
      final matched = listaContratos.where((c) =>
          c.inquilinoId == inquilino.id ||
          c.identificacionInquilino == inquilino.identificacion ||
          c.nombresInquilino.toLowerCase() == inquilino.nombresRazonSocial.toLowerCase()
      ).toList();

      expect(matched.length, equals(2));
      final totalMRR = matched.fold(0.0, (acc, c) => acc + c.valorMensualizado);
      final totalArea = matched.fold(0.0, (acc, c) => acc + c.totalMetraje);

      expect(totalMRR, equals(4000.0));
      expect(totalArea, equals(580.0));
    });

    test('DashboardKpiModel y InmueblesDesglose procesan métricas exclusivas de Land Banking', () {
      final jsonLandBanking = {
        "inmuebles": {
          "total": 12,
          "area_total": 450000.50,
          "disponible": 4,
          "aportado": 3,
          "disponible_sin_rellenar": 2,
          "en_desarrollo": 3
        }
      };

      final model = DashboardKpiModel.fromJson(jsonLandBanking);

      expect(model.inmuebles.total, equals(12));
      expect(model.inmuebles.areaTotal, equals(450000.50));
      expect(model.inmuebles.disponibles, equals(4));
      expect(model.inmuebles.aportados, equals(3));
      expect(model.inmuebles.disponibleSinRellenar, equals(2));
      expect(model.inmuebles.enDesarrollo, equals(3));
    });

    test('AppTheme asigna colores semánticos correctos a los 4 estados de Land Banking', () {
      expect(
        AppTheme.getColorForEstado('Disponible (Listo para desarrollo)'),
        equals(AppTheme.statusDisponible),
      );
      expect(
        AppTheme.getColorForEstado('Aportado (Fideicomiso)'),
        equals(AppTheme.statusAportado),
      );
      expect(
        AppTheme.getColorForEstado('Disponible / Sin Rellenar'),
        equals(AppTheme.statusSinRellenar),
      );
      expect(
        AppTheme.getColorForEstado('En Desarrollo / Rellenado'),
        equals(AppTheme.statusEnDesarrollo),
      );
    });

    test('InmuebleModel normaliza tipología Terreno (Land Banking)', () {
      expect(InmuebleModel.normalizeTipo('Terreno (Land Banking)'), equals('Terreno'));
      expect(InmuebleModel.normalizeTipo('terreno'), equals('Terreno'));
      expect(InmuebleModel.normalizeTipo('TERRENO'), equals('Terreno'));
    });

    test('DashboardKpiModel calcula exactamente la Renta Anual Proyectada (displayRentaAnual)', () {
      final model = DashboardKpiModel(
        inmuebles: InmueblesDesglose(total: 10),
        jerarquia: JerarquiaDesglose(),
        tasaOcupacion: 95.0,
        ingresosMensualesProyectados: 25000.0,
        distribucionTiposEstado: [],
      );

      expect(model.displayRentaMensual, equals(25000.0));
      expect(model.displayRentaAnual, equals(300000.0)); // 25,000 * 12
    });

    test('InmuebleModel calcula y expone valorM2 correctamente', () {
      // Caso 1: Calculado a partir de valorRentaBase y metraje (ej. Lote 1 de la API)
      final lote1 = InmuebleModel.fromJson({
        'id': 112,
        'nombre': 'Lote 1',
        'tipo': 'Terreno',
        'metraje': '878818.00',
        'valor_renta_base': '2416749.50',
      });
      expect(lote1.valorM2, closeTo(2.75, 0.01));

      // Caso 2: Proporcionado explícitamente en el JSON (valor_m2)
      final loteExplicit = InmuebleModel.fromJson({
        'id': 113,
        'nombre': 'Lote 2',
        'tipo': 'Terreno',
        'metraje': '1000.00',
        'valor_renta_base': '50000.00',
        'valor_m2': '60.00',
      });
      expect(loteExplicit.valorM2, equals(60.0));

      // Caso 3: Sin metraje o metraje 0
      final loteCero = InmuebleModel.fromJson({
        'id': 114,
        'nombre': 'Lote 3',
        'tipo': 'Terreno',
        'metraje': '0',
        'valor_renta_base': '50000.00',
      });
      expect(loteCero.valorM2, equals(0.0));
    });

    test('InmueblesDesglose deserializa valorM2Promedio correctamente', () {
      final desglose1 = InmueblesDesglose.fromMap({
        'total': 5,
        'valor_m2_promedio': '2.75',
      });
      expect(desglose1.valorM2Promedio, equals(2.75));

      final desglose2 = InmueblesDesglose.fromMap({
        'total': 5,
        'precio_m2_promedio': 3.50,
      });
      expect(desglose2.valorM2Promedio, equals(3.50));
    });

    test('InmueblesDesglose deserializa valorTotal correctamente', () {
      final desglose = InmueblesDesglose.fromMap({
        'total': 2,
        'valor_referencial_total': '4500000.00',
      });
      expect(desglose.valorTotal, equals(4500000.0));
    });

    test('ContratoModel maneja contratos con Renovación Automática y fechas proyectadas', () {
      final jsonAutoRenovado = {
        'id': 120,
        'numero_contrato': 'AUTO-2020-01',
        'fecha_inicio': '2020-01-01',
        'fecha_fin': '2021-01-01', // Fecha física original (hace años)
        'fecha_fin_real': '2027-01-01', // Ciclo actual proyectado matemáticamente por backend
        'is_auto_projected': true,
        'valor_pactado': 1800.0,
        'frecuencia_pago': 'mensual',
        'estado': 'vigente',
        'inquilino': 'Empresa Vital S.A.',
      };

      final contrato = ContratoModel.fromJson(jsonAutoRenovado);

      expect(contrato.isAutoProjected, isTrue);
      expect(contrato.fechaFinReal, equals('2027-01-01'));
      expect(contrato.fechaFinEffective, equals('2027-01-01'));
      // No debe estar expirado porque usa fechaFinReal (2027)
      expect(contrato.diasRestantes, greaterThan(0));
      expect(contrato.isExpirado, isFalse);
      // Antigüedad continua calculada desde 2020 contra DateTime.now()
      expect(contrato.aniosAntiguedad, greaterThanOrEqualTo(6));
    });

    test('ContratoModel reconoce correctamente un contrato expirado al concluir su vigencia', () {
      final jsonExpirado = {
        'id': 122,
        'numero_contrato': 'EXP-2020-01',
        'fecha_inicio': '2020-01-01',
        'fecha_fin': '2021-01-01',
        'valor_pactado': 1000.0,
        'frecuencia_pago': 'mensual',
        'estado': 'vigente',
        'inquilino': 'Inquilino Pasado',
      };

      final contrato = ContratoModel.fromJson(jsonExpirado);
      expect(contrato.diasRestantes, lessThan(0));
      expect(contrato.isExpirado, isTrue);
    });

    test('ContratoModel usa fechaFin normal como fallback cuando no hay fechaFinReal', () {
      final jsonNormal = {
        'id': 121,
        'numero_contrato': 'NORM-2025-01',
        'fecha_inicio': '2025-01-01',
        'fecha_fin': '2026-06-30',
        'valor_pactado': 1200.0,
        'frecuencia_pago': 'mensual',
        'estado': 'vigente',
        'inquilino': 'Cliente Normal',
      };

      final contrato = ContratoModel.fromJson(jsonNormal);

      expect(contrato.isAutoProjected, isFalse);
      expect(contrato.fechaFinReal, isNull);
      expect(contrato.fechaFinEffective, equals('2026-06-30'));
    });

    test('InmueblesRepository y InmueblesProvider aíslan Terreno pasando exclude_tipo', () async {
      final fakeRepo = _RecordingFakeInmueblesRepository();
      final provider = InmueblesProvider(fakeRepo);

      await provider.fetchInmuebles();

      // Debe pasar excludeTipo: 'Terreno' para aislar Land Banking del inventario comercial
      expect(fakeRepo.lastExcludeTipo, equals('Terreno'));

      // Si se filtra específicamente por Terreno, no debe excluirlo
      provider.setTipoFilter('Terreno');
      expect(fakeRepo.lastExcludeTipo, isNull);
      expect(fakeRepo.lastTipo, equals('Terreno'));
    });
    test('ContratoModel.fromJson extrae nombres reales de inquilino y referencias desde diversas llaves del backend', () {
      // Caso A: inquilino como objeto con razon_social y referencia en 'referencia'
      final c1 = ContratoModel.fromJson({
        'id': '201',
        'referencia': 'CTR-REF-201',
        'inquilino': {
          'id': '88',
          'razon_social': 'Logística Integral Transcontinental S.A.',
          'ruc': '1790012345001',
        },
        'valor_pactado': '4500.00',
        'fecha_inicio': '2025-01-01',
        'fecha_fin': '2026-01-01',
      });

      expect(c1.nombresInquilino, equals('Logística Integral Transcontinental S.A.'));
      expect(c1.numeroContrato, equals('CTR-REF-201'));
      expect(c1.identificacionInquilino, equals('1790012345001'));
      expect(c1.inquilinoId, equals(88));

      // Caso B: inquilino como ID numérico y nombre en 'inquilino_nombre'
      final c2 = ContratoModel.fromJson({
        'id': '202',
        'numero': 'CTR-NUM-202',
        'inquilino': 95,
        'inquilino_nombre': 'Corporación Farmacéutica Moderna',
        'cedula': '0912345678',
        'valor_pactado': '1800.00',
        'fecha_inicio': '2025-03-01',
        'fecha_fin': '2026-03-01',
      });

      expect(c2.nombresInquilino, equals('Corporación Farmacéutica Moderna'));
      expect(c2.numeroContrato, equals('CTR-NUM-202'));
      expect(c2.identificacionInquilino, equals('0912345678'));
      expect(c2.inquilinoId, equals(95));

      // Caso C: inquilino en llave 'cliente' y código en 'codigo'
      final c3 = ContratoModel.fromJson({
        'id': '203',
        'codigo': 'CTR-COD-203',
        'cliente': {
          'nombres_razon_social': 'Almacenes El Ahorro Cía. Ltda.',
          'identificacion': '0990001112001',
        },
        'valor_pactado': '2200.00',
        'fecha_inicio': '2024-06-01',
        'fecha_fin': '2025-06-01',
      });

      expect(c3.nombresInquilino, equals('Almacenes El Ahorro Cía. Ltda.'));
      expect(c3.numeroContrato, equals('CTR-COD-203'));
      expect(c3.identificacionInquilino, equals('0990001112001'));
    });

    test('InmuebleModel deserializa historial de contratos bajo llaves alternativas', () {
      final inmuebleJson = {
        'id': '10',
        'nombre': 'Bodega Premier 10',
        'tipo': 'Bodega',
        'valor_renta_base': '3000',
        'historial_contratos': [
          {
            'id': '501',
            'numero_contrato': 'CTR-BOD-501',
            'inquilino_nombre': 'Distribuciones Andinas S.A.',
            'valor_pactado': '3000',
            'fecha_inicio': '2024-01-01',
            'fecha_fin': '2025-01-01',
          }
        ],
      };

      final inmueble = InmuebleModel.fromJson(inmuebleJson);
      expect(inmueble.contratos.length, equals(1));
      expect(inmueble.contratos.first.numeroContrato, equals('CTR-BOD-501'));
      expect(inmueble.contratos.first.nombresInquilino, equals('Distribuciones Andinas S.A.'));
    });

    test('Cálculo de Área por Ubicación y Dirección agrupa y ordena de mayor a menor superficie en m²', () {
      final terrenos = [
        InmuebleModel(
          id: 1,
          nombre: 'Lote Costa 1',
          tipo: 'Terreno',
          direccion: 'Vía a la Costa Km 14',
          ciudad: 'Guayaquil',
          metraje: 150000.0,
          valorRentaBase: 0,
        ),
        InmuebleModel(
          id: 2,
          nombre: 'Lote Costa 2',
          tipo: 'Terreno',
          direccion: 'Vía a la Costa Km 14',
          ciudad: 'Guayaquil',
          metraje: 100000.0,
          valorRentaBase: 0,
        ),
        InmuebleModel(
          id: 3,
          nombre: 'Macrolote Daule',
          tipo: 'Terreno',
          direccion: 'Vía Daule Km 12',
          ciudad: 'Daule',
          metraje: 500000.0,
          valorRentaBase: 0,
        ),
        InmuebleModel(
          id: 4,
          nombre: 'Lote Samborondón',
          tipo: 'Terreno',
          direccion: 'Av. Samborondón',
          ciudad: 'Samborondón',
          metraje: 50000.0,
          valorRentaBase: 0,
        ),
      ];

      // Simular cálculo de agrupación por dirección
      final double totalArea = terrenos.fold(0.0, (acc, t) => acc + (t.metraje ?? 0.0));
      expect(totalArea, equals(800000.0));

      final Map<String, double> areaPorDireccion = {};
      for (final t in terrenos) {
        final dir = t.direccion!;
        areaPorDireccion[dir] = (areaPorDireccion[dir] ?? 0.0) + (t.metraje ?? 0.0);
      }

      final sortedEntries = areaPorDireccion.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      // La ubicación #1 debe ser Vía Daule Km 12 con 500,000 m² (62.5% del total)
      expect(sortedEntries.first.key, equals('Vía Daule Km 12'));
      expect(sortedEntries.first.value, equals(500000.0));
      expect((sortedEntries.first.value / totalArea * 100), equals(62.5));

      // La ubicación #2 debe ser Vía a la Costa Km 14 con 250,000 m² (31.25% del total)
      expect(sortedEntries[1].key, equals('Vía a la Costa Km 14'));
      expect(sortedEntries[1].value, equals(250000.0));

      // La ubicación #3 debe ser Av. Samborondón con 50,000 m² (6.25% del total)
      expect(sortedEntries[2].key, equals('Av. Samborondón'));
      expect(sortedEntries[2].value, equals(50000.0));
    });

    test('ContratoModel calcula antigüedad considerando el cierre de ciclo anual (día a víspera)', () {
      final contrato = ContratoModel(
        id: 999,
        fechaInicio: '2024-10-01',
        fechaFin: '2025-09-30',
        fechaFinReal: '2027-09-30',
        isAutoProjected: true,
        valorPactado: 1500,
        nombresInquilino: 'Empresa Test',
      );

      // Si hoy es 2026-09-30 o posterior, ha completado exactamente sus 2 años de contrato
      expect(contrato.aniosAntiguedad, greaterThanOrEqualTo(2));
    });

    test('InquilinoModel deserializa y serializa correctamente razon_social y email_recordatorios', () {
      final jsonSample = {
        'id': 42,
        'identificacion': '0992345678001',
        'nombres_razon_social': 'Almacenes El Éxito',
        'razon_social': 'Éxito Corp S.A.',
        'email': 'contacto@exito.com',
        'email_recordatorios': 'cobranzas@exito.com',
        'telefono': '0991234567',
        'direccion': 'Km 12 Vía Daule',
        'contratos_vigentes': 2,
      };

      final inq = InquilinoModel.fromJson(jsonSample);

      expect(inq.id, equals(42));
      expect(inq.identificacion, equals('0992345678001'));
      expect(inq.nombresRazonSocial, equals('Almacenes El Éxito'));
      expect(inq.razonSocial, equals('Éxito Corp S.A.'));
      expect(inq.email, equals('contacto@exito.com'));
      expect(inq.emailRecordatorios, equals('cobranzas@exito.com'));
      expect(inq.isActivo, isTrue);

      final exportedJson = inq.toJson();
      expect(exportedJson['nombres_razon_social'], equals('Almacenes El Éxito'));
      expect(exportedJson['razon_social'], equals('Éxito Corp S.A.'));
      expect(exportedJson['email'], equals('contacto@exito.com'));
      expect(exportedJson['email_recordatorios'], equals('cobranzas@exito.com'));
    });

    test('ContratoModel deserializa inquilinoRazonSocial y emailRecordatorios de JSON y child maps', () {
      final jsonConChildMap = {
        'id': 105,
        'numero_contrato': 'CTR-2026-X',
        'fecha_inicio': '2026-01-01',
        'fecha_fin': '2027-01-01',
        'valor_pactado': 3500.0,
        'inquilino': {
          'nombres_razon_social': 'Distribuidora Global',
          'razon_social': 'Global Logistics S.A.',
          'email': 'ventas@globallogistics.com',
          'email_recordatorios': 'pagos@globallogistics.com',
          'identificacion': '1799887766001',
          'telefono': '0987654321',
        },
      };

      final contrato = ContratoModel.fromJson(jsonConChildMap);

      expect(contrato.nombresInquilino, equals('Distribuidora Global'));
      expect(contrato.inquilinoRazonSocial, equals('Global Logistics S.A.'));
      expect(contrato.emailInquilino, equals('ventas@globallogistics.com'));
      expect(contrato.emailRecordatorios, equals('pagos@globallogistics.com'));

      final jsonFlat = {
        'id': 106,
        'numero_contrato': 'CTR-2026-Y',
        'fecha_inicio': '2026-01-01',
        'fecha_fin': '2027-01-01',
        'valor_pactado': 1200.0,
        'nombres_inquilino': 'Bodega Central',
        'inquilino_razon_social': 'Central Storage Cía. Ltda.',
        'email_inquilino': 'info@centralstorage.ec',
        'email_recordatorios': 'facturas@centralstorage.ec',
      };

      final contratoFlat = ContratoModel.fromJson(jsonFlat);

      expect(contratoFlat.nombresInquilino, equals('Bodega Central'));
      expect(contratoFlat.inquilinoRazonSocial, equals('Central Storage Cía. Ltda.'));
      expect(contratoFlat.emailInquilino, equals('info@centralstorage.ec'));
      expect(contratoFlat.emailRecordatorios, equals('facturas@centralstorage.ec'));

      final copy = contratoFlat.copyWith(
        inquilinoRazonSocial: 'Nueva Razón Social S.A.',
        emailRecordatorios: 'nuevo_smtp@centralstorage.ec',
      );
      expect(copy.inquilinoRazonSocial, equals('Nueva Razón Social S.A.'));
      expect(copy.emailRecordatorios, equals('nuevo_smtp@centralstorage.ec'));

      final toJson = contrato.toJson();
      expect(toJson['inquilino_razon_social'], equals('Global Logistics S.A.'));
      expect(toJson['email_recordatorios'], equals('pagos@globallogistics.com'));
    });

    test('ParetoResumenModel y ParetoItemModel deserializan correctamente y calculan métricas 80/20', () {
      final jsonSample = {
        "total_mrr": 789125.0,
        "total_empresas": 15,
        "mrr_top_ten": 673500.0,
        "participacion_top_ten_pct": 85.35,
        "top_ten": [
          {
            "posicion": 1,
            "empresa": "TIENDAS TUTI TTDE S.A.",
            "ruc": "0000000014, 0000000007",
            "mrr": 222871.88,
            "total_locales": 2,
            "sucursales": "Tuti | Tuti CDI",
            "participacion_pct": 28.24,
            "acumulado_pct": 28.24,
            "es_vital_80": true
          },
          {
            "posicion": 2,
            "empresa": "CORPORACION FAVORITA C.A.",
            "ruc": "1790016919001",
            "mrr": 150000.0,
            "total_locales": 1,
            "sucursales": "Supermaxi",
            "participacion_pct": 19.01,
            "acumulado_pct": 47.25,
            "es_vital_80": true
          }
        ],
        "ranking_completo": []
      };

      final resumen = ParetoResumenModel.fromJson(jsonSample);

      expect(resumen.totalMrr, equals(789125.0));
      expect(resumen.totalEmpresas, equals(15));
      expect(resumen.mrrTopTen, equals(673500.0));
      expect(resumen.participacionTopTenPct, equals(85.35));
      expect(resumen.topTen.length, equals(2));
      expect(resumen.mrrResto, closeTo(115625.0, 0.01));
      expect(resumen.participacionRestoPct, closeTo(14.65, 0.01));
      expect(resumen.vitalCount, equals(2));

      final first = resumen.topTen.first;
      expect(first.posicion, equals(1));
      expect(first.medal, equals('🥇 1°'));
      expect(first.empresa, equals('TIENDAS TUTI TTDE S.A.'));
      expect(first.ruc, equals('0000000014, 0000000007'));
      expect(first.mrr, equals(222871.88));
      expect(first.totalLocales, equals(2));
      expect(first.hasMultipleLocales, isTrue);
      expect(first.sucursales, equals('Tuti | Tuti CDI'));
      expect(first.hasDetailedSucursales, isTrue);
      expect(first.participacionPct, equals(28.24));
      expect(first.acumuladoPct, equals(28.24));
      expect(first.esVital80, isTrue);

      final second = resumen.topTen[1];
      expect(second.posicion, equals(2));
      expect(second.medal, equals('🥈 2°'));
    });

    test('DashboardKpiModel deserializa pareto_top_ten correctamente', () {
      final jsonKpis = {
        "inmuebles": {"total": 50},
        "jerarquia": {"princ_activas": 5, "princ_inactivas": 0, "sub_activas": 45, "sub_inactivas": 0},
        "tasa_ocupacion": 92.0,
        "ingresos_mensuales_proyectados": 50000.0,
        "distribucion_tipos_estado": [],
        "pareto_top_ten": {
          "total_mrr": 50000.0,
          "total_empresas": 8,
          "mrr_top_ten": 45000.0,
          "participacion_top_ten_pct": 90.0,
          "top_ten": [
            {
              "posicion": 1,
              "empresa": "FARMACIAS ECONOMICAS S.A.",
              "ruc": "1791234567001",
              "mrr": 20000.0,
              "total_locales": 3,
              "sucursales": "Norte | Centro | Sur",
              "participacion_pct": 40.0,
              "acumulado_pct": 40.0,
              "es_vital_80": true
            }
          ]
        }
      };

      final model = DashboardKpiModel.fromJson(jsonKpis);

      expect(model.paretoTopTen, isNotNull);
      expect(model.paretoTopTen!.totalMrr, equals(50000.0));
      expect(model.paretoTopTen!.topTen.length, equals(1));
      expect(model.paretoTopTen!.topTen.first.empresa, equals('FARMACIAS ECONOMICAS S.A.'));
      expect(model.paretoTopTen!.topTen.first.totalLocales, equals(3));
    });

    test('DeudaDashboardModel y ProyectoDeudaModel deserializan métricas de pasivos y tramos', () {
      final sampleJson = {
        "success": true,
        "corte_fecha": "30 de septiembre de 2026",
        "resumen": {
          "total_proyectos": 9,
          "deuda_total_consolidada": 43250100.0,
          "monto_original_registrado": 52190000.0,
          "porcentaje_reduccion_total": 17.13,
          "pago_mensual_registrado": 540200.0,
          "reduccion_neta_capital": 8939900.0,
          "pago_anualizado": 6482400.0,
          "rentas_mensuales_vigentes": 620000.0,
          "flujo_neto_mensual": 79800.0
        },
        "distribucion_bancos": [],
        "proyectos": [
          {
            "id": 1,
            "slug_id": "ceisa",
            "name": "CEISA",
            "bank": "Banco Bolivariano / Consorcio",
            "original": 12000000.0,
            "balance": 8450000.0,
            "monthly": 150000.0,
            "start": "2024-01-01",
            "end": "2034-01-01",
            "rate": "8.75%",
            "note": "Crédito corporativo",
            "capital_reducido": 3550000.0,
            "porcentaje_reducido": 29.58,
            "tipo_amortizacion": "frances",
            "parts": [
              {
                "id": 101,
                "descripcion": "Tramo A - Infraestructura",
                "banco": "Banco Bolivariano",
                "monto": 4225000.0
              }
            ]
          }
        ]
      };

      final dashboard = DeudaDashboardModel.fromJson(sampleJson);
      expect(dashboard.resumen.totalProyectos, equals(9));
      expect(dashboard.resumen.deudaTotalConsolidada, equals(43250100.0));
      expect(dashboard.proyectos.length, equals(1));
      expect(dashboard.proyectos.first.name, equals('CEISA'));
      expect(dashboard.proyectos.first.esDeudaOperativa, isTrue);
      expect(dashboard.proyectos.first.parts?.length, equals(1));
      expect(dashboard.proyectos.first.parts?.first.descripcion, equals('Tramo A - Infraestructura'));
    });

    test('ProyectoDeudaModel y DeudaResumenModel procesan correctamente flag es_deuda_operativa', () {
      final pjOperativa = ProyectoDeudaModel.fromJson({
        "id": 10,
        "name": "Tuti Machala",
        "balance": 10554000.0,
        "es_deuda_operativa": 1,
      });
      final pjNoOperativa = ProyectoDeudaModel.fromJson({
        "id": 11,
        "name": "Préstamo Accionistas",
        "balance": 500000.0,
        "es_deuda_operativa": false,
      });
      final resumen = DeudaResumenModel.fromJson({
        "deuda_total_consolidada": 11054000.0,
        "saldo_deuda_operativa": 10554000.0,
        "pago_mensual_registrado": 150000.0,
        "pago_mensual_operativo": 134679.76,
        "proyectos_operativos_count": 1,
        "rentas_mensuales_vigentes": 150000.0,
        "flujo_neto_mensual": 15320.24,
        "cobertura_dscr": 1.11,
      });

      expect(pjOperativa.esDeudaOperativa, isTrue);
      expect(pjNoOperativa.esDeudaOperativa, isFalse);
      expect(resumen.saldoDeudaOperativa, equals(10554000.0));
      expect(resumen.pagoMensualOperativo, equals(134679.76));
      expect(resumen.proyectosOperativosCount, equals(1));
      expect(resumen.coberturaDscr, equals(1.11));
    });

    test('ApiConstants expone estadoVendido y lo incluye en la lista de estados para filtros', () {
      expect(ApiConstants.estadoVendido, equals('vendido'));
      expect(ApiConstants.estadosInmueble, contains(ApiConstants.estadoVendido));
    });

    test('InmuebleModel reconoce propiedades enajenadas con isVendido', () {
      final inm1 = InmuebleModel(id: 1, nombre: 'Bodega M1-01', tipo: 'Bodega', valorRentaBase: 1000, estado: 'vendido');
      final inm2 = InmuebleModel(id: 2, nombre: 'Bodega M1-02', tipo: 'Bodega', valorRentaBase: 1000, estado: 'enajenado');
      final inm3 = InmuebleModel(id: 3, nombre: 'Bodega M2-01', tipo: 'Bodega', valorRentaBase: 1000, estado: 'rentado');

      expect(inm1.isVendido, isTrue);
      expect(inm1.isRentado, isFalse);
      expect(inm1.isDisponible, isFalse);

      expect(inm2.isVendido, isTrue);
      expect(inm3.isVendido, isFalse);
      expect(inm3.isRentado, isTrue);
    });

    test('InmueblesDesglose deserializa vendidos y área vendida excluyéndolos del total leasable activo', () {
      final jsonSample = {
        "total": 100,
        "rentado": 80,
        "disponible": 15,
        "mantenimiento": 5,
        "vendidos": 12,
        "area_total": 25000.0,
        "area_vendida": 4500.0,
      };

      final desglose = InmueblesDesglose.fromMap(jsonSample);
      expect(desglose.total, equals(100));
      expect(desglose.vendidos, equals(12));
      expect(desglose.areaVendida, equals(4500.0));

      // Fallback total sin valor explícito de total: debe sumar únicamente activos operativos (80+15+5=100) y no sumar los 12 vendidos
      final jsonFallback = {
        "rentados": 80,
        "disponibles": 15,
        "mantenimiento": 5,
        "vendidos": 12,
      };
      final desgloseFallback = InmueblesDesglose.fromMap(jsonFallback);
      expect(desgloseFallback.total, equals(100));
      expect(desgloseFallback.vendidos, equals(12));

      // Deserialización desde List de estados
      final listSample = [
        {"estado": "rentado", "cantidad": 50},
        {"estado": "disponible", "cantidad": 10},
        {"estado": "mantenimiento", "cantidad": 2},
        {"estado": "vendido", "cantidad": 8},
      ];
      final desgloseList = InmueblesDesglose.fromJson(listSample);
      expect(desgloseList.total, equals(62));
      expect(desgloseList.vendidos, equals(8));
      expect(desgloseList.rentados, equals(50));
      expect(desgloseList.disponibles, equals(10));
    });

    test('InmueblesProvider excluye activos vendidos del inventario comercial activo y permite consultarlos aislados', () async {
      final mockData = [
        InmuebleModel(id: 1, nombre: 'Bodega M1-01', tipo: 'Bodega', valorRentaBase: 1000, estado: 'rentado'),
        InmuebleModel(id: 2, nombre: 'Bodega M1-02', tipo: 'Bodega', valorRentaBase: 1000, estado: 'disponible'),
        InmuebleModel(id: 3, nombre: 'Bodega M1-03', tipo: 'Bodega', valorRentaBase: 1000, estado: 'mantenimiento'),
        InmuebleModel(id: 4, nombre: 'Bodega M1-04', tipo: 'Bodega', valorRentaBase: 1000, estado: 'vendido'),
        InmuebleModel(id: 5, nombre: 'Bodega M1-05', tipo: 'Bodega', valorRentaBase: 1000, estado: 'vendido'),
      ];

      final provider = InmueblesProvider(_FakeInmueblesRepository(mockData));
      await provider.fetchInmuebles();

      expect(provider.inmuebles.length, equals(3)); // excluye las 2 vendidas de la lista principal
      expect(provider.totalRentados, equals(1));
      expect(provider.totalDisponibles, equals(1));
      expect(provider.totalOtrosEstados, equals(1)); // solo mantenimiento
      expect(provider.totalVendidos, equals(0));

      provider.setEstadoFilter('vendido');
      await Future.delayed(Duration.zero);
      expect(provider.totalVendidos, equals(2));
    });

    test('ContratosProvider excluye contratos asociados a inmuebles vendidos', () async {
      final mockContratos = [
        ContratoModel.fromJson({
          "id": 10,
          "numero_contrato": "CTR-ACTIVO",
          "fecha_inicio": "2026-01-01",
          "fecha_fin": "2027-01-01",
          "valor_pactado": 2500.0,
          "estado": "vigente",
          "inquilino": "Cliente Activo",
          "inmueble_nombre": "Bodega M2-01",
          "inmueble_estado": "rentado",
        }),
        ContratoModel.fromJson({
          "id": 11,
          "numero_contrato": "CTR-VENDIDO",
          "fecha_inicio": "2025-01-01",
          "fecha_fin": "2026-12-31",
          "valor_pactado": 3000.0,
          "estado": "vigente",
          "inquilino": "Cliente Anterior",
          "inmueble_nombre": "Bodega M1-01",
          "inmueble_estado": "vendido",
        }),
      ];

      final provider = ContratosProvider(_FakeContratosRepository(mockContratos));
      await provider.fetchContratos();

      expect(provider.contratos.length, equals(1));
      expect(provider.contratos.first.numeroContrato, equals('CTR-ACTIVO'));
      expect(provider.mrr, equals(2500.0));
    });

    test('ReporteVentasResponse deserializa resumen y ventas en bloque correctamente', () {
      final json = {
        "resumen": {
          "total_ventas_usd": 4500000.0,
          "total_transacciones": 2,
          "total_unidades_fisicas_vendidas": 35,
          "total_m2_vendidos": 14439.0,
          "precio_promedio_m2": 311.66,
        },
        "ventas": [
          {
            "id": 1,
            "inmueble_id": 58,
            "inmueble_nombre": "M1 - Bodega 01",
            "es_venta_bloque": 1,
            "sector_grupo": "Sector M1",
            "cantidad_unidades": 12,
            "comprador_nombre": "Corporación Industrial S.A.",
            "comprador_identificacion": "0990000000001",
            "fecha_venta": "2026-11-15",
            "precio_venta": 2500000.0,
            "superficie_total_calculada": 8000.0,
            "area_bodega_m2": 6500.0,
            "area_patio_m2": 1500.0,
            "precio_m2": 312.50,
            "escritura_numero": "ESC-2026-110",
            "notaria": "Notaría 14",
          }
        ]
      };

      final parsed = ReporteVentasResponse.fromJson(json);
      expect(parsed.resumen.totalVentasUsd, equals(4500000.0));
      expect(parsed.resumen.totalUnidadesFisicasVendidas, equals(35));
      expect(parsed.ventas.length, equals(1));
      expect(parsed.ventas.first.esVentaBloque, isTrue);
      expect(parsed.ventas.first.cantidadUnidades, equals(12));
      expect(parsed.ventas.first.displayNombre, contains('Sector M1'));
    });

    test('DashboardProvider preserva tasa de ocupación exacta y excluye activos vendidos del área total leasable', () async {
      final baseKpis = DashboardKpiModel.fromJson({
        "tasa_ocupacion": 99.11,
        "ingresos_mensuales_proyectados": 733215.0,
        "inmuebles": {
          "total": 76,
          "rentado": 72,
          "disponible": 4,
          "vendidos": 35,
          "area_total": 152364.0,
          "area_rentada": 151008.0,
        }
      });

      final mockInmuebles = [
        InmuebleModel(id: 1, nombre: 'Nave Rentada', tipo: 'Bodega', valorRentaBase: 733215, metraje: 151008, estado: 'rentado'),
        InmuebleModel(id: 2, nombre: 'Bodega Disponible', tipo: 'Bodega', valorRentaBase: 5000, metraje: 1356, estado: 'disponible'),
        InmuebleModel(id: 3, nombre: 'Bodega Vendida M1', tipo: 'Bodega', valorRentaBase: 0, metraje: 14439, estado: 'vendido'),
      ];

      final provider = DashboardProvider(
        _FakeDashboardRepository(baseKpis),
        _FakeInmueblesRepository(mockInmuebles),
      );

      await provider.fetchDashboard();

      expect(provider.kpis?.displayTasaOcupacion, equals(99.11));
      expect(provider.kpis?.displayAreaOcupada, equals(151008.0));
      expect(provider.kpis?.displayAreaTotal, equals(152364.0));
    });
  });

  group('Ventas en Bloque y Expediente de Compraventa', () {
    test('VentaInmuebleModel usa tituloOperacion y parsea unidadesDetalle sin mostrar la primera bodega como título', () {
      final json = {
        'id': 12,
        'inmueble_id': 58,
        'inmueble_nombre': 'M1 – Bodega 01',
        'titulo_operacion': 'SECTOR M1-M2-M4',
        'es_venta_bloque': true,
        'sector_grupo': 'SECTOR M1-M2-M4',
        'cantidad_unidades': 2,
        'unidades_detalle': [
          {'id': 58, 'nombre': 'M1 – Bodega 01', 'tipo': 'Bodega', 'metraje': 280.0, 'estado': 'Vendido'},
          {'id': 59, 'nombre': 'M1 – Bodega 02', 'tipo': 'Bodega', 'metraje': 310.5, 'estado': 'Vendido'},
        ],
        'comprador_nombre': 'UNIONGLOB CIA. LTDA.',
        'fecha_venta': '2026-11-06',
        'precio_venta': 7050000,
        'superficie_total_calculada': 14435.07,
        'precio_m2': 488.39,
      };

      final venta = VentaInmuebleModel.fromJson(json);

      expect(venta.displayNombre, equals('SECTOR M1-M2-M4'));
      expect(venta.tituloOperacion, equals('SECTOR M1-M2-M4'));
      expect(venta.inmuebleNombre, equals('M1 – Bodega 01'));
      expect(venta.esVentaBloque, isTrue);
      expect(venta.cantidadUnidades, equals(2));
      expect(venta.unidadesDetalle.length, equals(2));
      expect(venta.unidadesDetalle[1].nombre, equals('M1 – Bodega 02'));
      expect(venta.unidadesDetalle[1].metraje, equals(310.5));
    });

    test('VentaInmuebleModel resuelve título fallback en bloque sin sectorGrupo ni tituloOperacion', () {
      final json = {
        'id': 15,
        'inmueble_id': 99,
        'inmueble_nombre': 'M1 – Bodega 01',
        'es_venta_bloque': true,
        'cantidad_unidades': 3,
        'comprador_nombre': 'Cliente X',
        'fecha_venta': '2026-11-10',
        'precio_venta': 500000,
      };

      final venta = VentaInmuebleModel.fromJson(json);
      expect(venta.displayNombre, equals('Venta en Bloque (3 unidades)'));
    });

    test('VentaInmuebleModel mantiene nombre de inmueble para venta individual', () {
      final json = {
        'id': 16,
        'inmueble_id': 101,
        'inmueble_nombre': 'Bodega Norte 5',
        'es_venta_bloque': false,
        'comprador_nombre': 'Cliente Y',
        'fecha_venta': '2026-11-12',
        'precio_venta': 250000,
      };

      final venta = VentaInmuebleModel.fromJson(json);
      expect(venta.displayNombre, equals('Bodega Norte 5'));
    });
  });
}

class _FakeDashboardRepository implements DashboardRepository {
  final DashboardKpiModel mockKpis;
  _FakeDashboardRepository(this.mockKpis);

  @override
  Future<DashboardKpiModel> getResumen({int? padreId, String? excludeTipo, String? tipo}) async {
    return mockKpis;
  }

  @override
  Future<TenantPerfilModel?> getTenantPerfil() async => null;

  @override
  Future<ParetoResumenModel?> getParetoRenta() async => null;

  @override
  Future<ReporteVentasResponse?> getReporteVentas() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeContratosRepository implements ContratosRepository {
  final List<ContratoModel> mockList;
  _FakeContratosRepository(this.mockList);

  @override
  Future<List<ContratoModel>> getContratos({
    String? buscar,
    String? orden,
    bool excludeVendidos = true,
  }) async {
    return mockList;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeInmueblesRepository implements InmueblesRepository {
  final List<InmuebleModel> mockList;
  _FakeInmueblesRepository(this.mockList);

  @override
  Future<List<InmuebleModel>> getInmuebles({
    String? estado,
    String? tipo,
    String? excludeTipo,
    String? buscar,
    String? propietario,
    int? padreId,
    String? orden,
  }) async {
    return mockList;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingFakeInmueblesRepository implements InmueblesRepository {
  String? lastExcludeTipo;
  String? lastTipo;

  @override
  Future<List<InmuebleModel>> getInmuebles({
    String? estado,
    String? tipo,
    String? excludeTipo,
    String? buscar,
    String? propietario,
    int? padreId,
    String? orden,
  }) async {
    lastExcludeTipo = excludeTipo;
    lastTipo = tipo;
    return [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
