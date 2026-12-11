import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/inmueble_model.dart';
import '../../../data/models/venta_inmueble_model.dart';
import '../../../logic/dashboard_provider.dart';
import '../../widgets/status_badge.dart';
import '../inmuebles/inmueble_detail_screen.dart';
import 'venta_detail_screen.dart';

/// Pantalla Independiente de Inmuebles Vendidos y Reporte de Compraventas (/reportes/ventas).
class VentasInmueblesScreen extends StatefulWidget {
  const VentasInmueblesScreen({super.key});

  @override
  State<VentasInmueblesScreen> createState() => _VentasInmueblesScreenState();
}

class _VentasInmueblesScreenState extends State<VentasInmueblesScreen> {
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<DashboardProvider>(context, listen: false).fetchReporteVentas(forceRefresh: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = Provider.of<DashboardProvider>(context);
    final reporte = provider.reporteVentas;
    final resumen = reporte?.resumen;
    final ventas = reporte?.ventas ?? [];
    final vendidos = provider.vendidosInmuebles;

    final filteredVentas = ventas.where((v) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return v.displayNombre.toLowerCase().contains(q) ||
          v.inmuebleNombre.toLowerCase().contains(q) ||
          v.compradorNombre.toLowerCase().contains(q) ||
          (v.escrituraNumero ?? '').toLowerCase().contains(q) ||
          (v.sectorGrupo ?? '').toLowerCase().contains(q) ||
          v.unidadesDetalle.any((u) => u.nombre.toLowerCase().contains(q));
    }).toList();

    final filteredUnidades = vendidos.where((i) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return i.nombre.toLowerCase().contains(q) ||
          (i.direccion ?? '').toLowerCase().contains(q) ||
          (i.ciudad ?? '').toLowerCase().contains(q) ||
          (i.propietario ?? '').toLowerCase().contains(q);
    }).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Inmuebles Vendidos',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              Text(
                'Compraventas y Activos Desincorporados',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.normal,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Actualizar',
              onPressed: () => provider.fetchReporteVentas(forceRefresh: true),
            ),
          ],
          bottom: TabBar(
            labelColor: AppTheme.statusVendido,
            unselectedLabelColor: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            indicatorColor: AppTheme.statusVendido,
            tabs: [
              Tab(text: 'Compraventas (${filteredVentas.length})'),
              Tab(text: 'Unidades (${filteredUnidades.length})'),
            ],
          ),
        ),
        body: provider.isLoadingVentas && reporte == null && vendidos.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // Resumen Ejecutivo Superior
                  _buildResumenHeader(resumen, vendidos, isDark),

                  // Buscador rápido
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: TextField(
                      onChanged: (val) => setState(() => _searchQuery = val.trim()),
                      decoration: InputDecoration(
                        hintText: 'Buscar por sector, bodega, comprador o escritura...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        isDense: true,
                        filled: true,
                        fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Contenido de Pestañas
                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildVentasTab(filteredVentas, isDark, provider),
                        _buildUnidadesTab(filteredUnidades, isDark, provider),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildResumenHeader(VentaResumenModel? resumen, List<InmuebleModel> vendidos, bool isDark) {
    final totalUsd = resumen?.totalVentasUsd ?? 0.0;
    final totalUnidades = (resumen != null && resumen.totalUnidadesFisicasVendidas > 0)
        ? resumen.totalUnidadesFisicasVendidas
        : vendidos.length;
    final totalM2 = (resumen != null && resumen.totalM2Vendidos > 0)
        ? resumen.totalM2Vendidos
        : vendidos.fold(0.0, (sum, i) => sum + (i.metraje ?? 0.0));
    final precioM2 = (resumen != null && resumen.precioPromedioM2 > 0)
        ? resumen.precioPromedioM2
        : (totalM2 > 0 ? totalUsd / totalM2 : 0.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: _buildMiniKpi(
              label: 'Total Vendido',
              value: AppFormatters.currencyNoDecimals(totalUsd),
              sub: '${resumen?.totalTransacciones ?? 0} operaciones',
              color: AppTheme.statusVendido,
              isDark: isDark,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildMiniKpi(
              label: 'Unidades / Área',
              value: '$totalUnidades unid.',
              sub: '${AppFormatters.number(totalM2.toInt())} m² • \$${precioM2.toStringAsFixed(0)}/m²',
              color: const Color(0xFF0D9488),
              isDark: isDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniKpi({
    required String label,
    required String value,
    required String sub,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: TextStyle(
              fontSize: 11,
              color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildVentasTab(List<VentaInmuebleModel> ventas, bool isDark, DashboardProvider provider) {
    if (ventas.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.sell_outlined,
                size: 48,
                color: isDark ? const Color(0xFF475569) : const Color(0xFF94A3B8),
              ),
              const SizedBox(height: 12),
              Text(
                'No hay compraventas registradas',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Las escrituras y ventas en bloque registradas aparecerán en este reporte.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.fetchReporteVentas(forceRefresh: true),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: ventas.length,
        itemBuilder: (ctx, idx) => _buildVentaCard(ventas[idx], isDark),
      ),
    );
  }

  Widget _buildVentaCard(VentaInmuebleModel v, bool isDark) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: (v.id > 0 || v.inmuebleId > 0)
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => VentaDetailScreen(venta: v),
                  ),
                );
              }
            : null,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.statusVendido.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.sell_rounded, color: AppTheme.statusVendido, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v.displayNombre,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.statusVendido.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                v.esVentaBloque
                                    ? 'BLOQUE • ${v.cantidadUnidades} UNID.'
                                    : 'INDIVIDUAL',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.statusVendido,
                                ),
                              ),
                            ),
                            if (v.fechaVenta.isNotEmpty)
                              Text(
                                'Fecha: ${v.fechaVenta}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        AppFormatters.currencyNoDecimals(v.precioVenta),
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.statusVendido,
                        ),
                      ),
                      if (v.precioM2 > 0)
                        Text(
                          '\$${v.precioM2.toStringAsFixed(2)} / m²',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 18),
              Row(
                children: [
                  const Icon(Icons.person_outline_rounded, size: 15, color: Color(0xFF64748B)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Comprador: ${v.compradorNombre}${(v.compradorIdentificacion != null && v.compradorIdentificacion!.isNotEmpty) ? ' (${v.compradorIdentificacion})' : ''}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  if (v.superficieTotal > 0)
                    Text(
                      'Superficie: ${AppFormatters.area(v.superficieTotal)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                      ),
                    ),
                  if (v.areaBodegaM2 > 0)
                    Text(
                      'Bodega: ${AppFormatters.area(v.areaBodegaM2)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                      ),
                    ),
                  if (v.areaPatioM2 > 0)
                    Text(
                      'Patio: ${AppFormatters.area(v.areaPatioM2)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                      ),
                    ),
                ],
              ),
              if ((v.escrituraNumero != null && v.escrituraNumero!.isNotEmpty) ||
                  (v.notaria != null && v.notaria!.isNotEmpty)) ...[
                const SizedBox(height: 6),
                Text(
                  '${(v.escrituraNumero != null && v.escrituraNumero!.isNotEmpty) ? 'Escritura: ${v.escrituraNumero}' : ''}${(v.escrituraNumero != null && v.escrituraNumero!.isNotEmpty && v.notaria != null && v.notaria!.isNotEmpty) ? ' • ' : ''}${v.notaria ?? ''}',
                  style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUnidadesTab(List<InmuebleModel> unidades, bool isDark, DashboardProvider provider) {
    if (unidades.isEmpty) {
      return Center(
        child: Text(
          'No se encontraron unidades en estado vendido.',
          style: TextStyle(
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.fetchReporteVentas(forceRefresh: true),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: unidades.length,
        itemBuilder: (ctx, idx) {
          final inm = unidades[idx];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              leading: CircleAvatar(
                backgroundColor: AppTheme.statusVendido.withValues(alpha: 0.12),
                child: Icon(
                  AppTheme.getIconForType(inm.tipo),
                  color: AppTheme.statusVendido,
                  size: 20,
                ),
              ),
              title: Text(
                inm.nombre,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    const StatusBadge(status: 'vendido', isSmall: true),
                    const SizedBox(width: 8),
                    if (inm.metraje != null && inm.metraje! > 0)
                      Text(
                        AppFormatters.area(inm.metraje),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                        ),
                      ),
                    if (inm.ciudad != null && inm.ciudad!.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '• ${inm.ciudad}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => InmuebleDetailScreen(
                      inmuebleId: inm.id,
                      inmuebleInitial: inm,
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
