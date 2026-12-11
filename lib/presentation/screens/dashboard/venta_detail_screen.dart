import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/venta_inmueble_model.dart';
import '../inmuebles/inmueble_detail_screen.dart';

/// Pantalla de Expediente de Compraventa (para ventas individuales y ventas en bloque).
class VentaDetailScreen extends StatelessWidget {
  final VentaInmuebleModel venta;

  const VentaDetailScreen({super.key, required this.venta});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final mutedColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expediente de Compraventa'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Cabecera ejecutiva de la operación
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2E1065).withValues(alpha: 0.45) : const Color(0xFFFAF5FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? const Color(0xFF7E22CE) : const Color(0xFFD8B4FE),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.statusVendido,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'ACTIVO ENAJENADO • COMPRAVENTA',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    if (venta.esVentaBloque)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF581C87) : const Color(0xFFF3E8FF),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: const Color(0xFFA855F7)),
                        ),
                        child: Text(
                          'VENTA EN BLOQUE • ${venta.cantidadUnidades} UNIDADES',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : const Color(0xFF6B21A8),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  venta.displayNombre,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : const Color(0xFF581C87),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  venta.esVentaBloque
                      ? 'Operación consolidada de ${venta.cantidadUnidades} unidades desincorporadas de la cartera activa.'
                      : 'Inmueble vendido y desincorporado de la cartera de renta activa.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: isDark ? const Color(0xFFD8B4FE) : const Color(0xFF7E22CE),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PRECIO DE VENTA ACORDADO',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: mutedColor,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppFormatters.currencyNoDecimals(venta.precioVenta),
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.statusVendido,
                          ),
                        ),
                      ],
                    ),
                    if (venta.precioM2 > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: borderColor),
                        ),
                        child: Text(
                          '\$${venta.precioM2.toStringAsFixed(2)} / m²',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: titleColor,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Datos de Comprador y Operación
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Detalles de la Operación',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
                const Divider(height: 20),
                _detailRow(Icons.person_outline_rounded, 'Comprador / Adquirente', venta.compradorNombre, titleColor, mutedColor),
                if (venta.compradorIdentificacion != null && venta.compradorIdentificacion!.isNotEmpty)
                  _detailRow(Icons.badge_outlined, 'RUC / Cédula', venta.compradorIdentificacion!, titleColor, mutedColor),
                _detailRow(Icons.calendar_today_rounded, 'Fecha de Compraventa', venta.fechaVenta.isNotEmpty ? venta.fechaVenta : 'No registrada', titleColor, mutedColor),
                if (venta.formaPago != null && venta.formaPago!.isNotEmpty)
                  _detailRow(Icons.payments_outlined, 'Forma de Pago', venta.formaPago!, titleColor, mutedColor),
                _detailRow(
                  Icons.square_foot_rounded,
                  'Superficie Total Vendida',
                  '${venta.superficieTotal.toStringAsFixed(2)} m²${(venta.areaBodegaM2 > 0 || venta.areaPatioM2 > 0) ? ' (Bodega: ${venta.areaBodegaM2.toStringAsFixed(2)} m² | Patio: ${venta.areaPatioM2.toStringAsFixed(2)} m²)' : ''}',
                  titleColor,
                  mutedColor,
                ),
                if (venta.inmuebleCiudad != null && venta.inmuebleCiudad!.isNotEmpty)
                  _detailRow(Icons.location_on_outlined, 'Ciudad / Ubicación', venta.inmuebleCiudad!, titleColor, mutedColor),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Datos Notariales y Observaciones
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Información Notarial y Registro',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
                const Divider(height: 20),
                _detailRow(Icons.account_balance_outlined, 'Notaría', (venta.notaria != null && venta.notaria!.isNotEmpty) ? venta.notaria! : 'No registrada', titleColor, mutedColor),
                _detailRow(Icons.description_outlined, 'N° Escritura', (venta.escrituraNumero != null && venta.escrituraNumero!.isNotEmpty) ? venta.escrituraNumero! : 'Pendiente', titleColor, mutedColor),
                _detailRow(Icons.verified_outlined, 'Inscripción Registro', (venta.inscripcionRegistro != null && venta.inscripcionRegistro!.isNotEmpty) ? venta.inscripcionRegistro! : 'Pendiente', titleColor, mutedColor),
                if (venta.observaciones != null && venta.observaciones!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'OBSERVACIONES DE CIERRE',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: mutedColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          venta.observaciones!.trim(),
                          style: TextStyle(fontSize: 13, color: titleColor),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Unidades Agrupadas / Inmueble vinculado
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        venta.esVentaBloque
                            ? 'Unidades Agrupadas (${venta.unidadesDetalle.isNotEmpty ? venta.unidadesDetalle.length : venta.cantidadUnidades})'
                            : 'Inmueble Vinculado',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                    ),
                    Text(
                      'Toca para ver ficha',
                      style: TextStyle(fontSize: 11, color: mutedColor),
                    ),
                  ],
                ),
                const Divider(height: 20),
                if (venta.unidadesDetalle.isNotEmpty)
                  ...venta.unidadesDetalle.map((u) => _buildUnidadTile(context, u, isDark, borderColor, titleColor, mutedColor))
                else
                  _buildUnidadTile(
                    context,
                    VentaUnidadItem(
                      id: venta.inmuebleId,
                      nombre: venta.inmuebleNombre,
                      tipo: venta.inmuebleTipo,
                      metraje: venta.superficieTotal,
                    ),
                    isDark,
                    borderColor,
                    titleColor,
                    mutedColor,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value, Color titleColor, Color mutedColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: mutedColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 11, color: mutedColor, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: TextStyle(fontSize: 13.5, color: titleColor, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnidadTile(
    BuildContext context,
    VentaUnidadItem u,
    bool isDark,
    Color borderColor,
    Color titleColor,
    Color mutedColor,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: AppTheme.statusVendido.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.warehouse_outlined, size: 18, color: AppTheme.statusVendido),
        ),
        title: Text(
          u.nombre,
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: titleColor),
        ),
        subtitle: Text(
          '${u.tipo} • ${u.metraje.toStringAsFixed(2)} m²',
          style: TextStyle(fontSize: 11.5, color: mutedColor),
        ),
        trailing: Icon(Icons.chevron_right_rounded, color: mutedColor),
        onTap: u.id > 0
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => InmuebleDetailScreen(inmuebleId: u.id),
                  ),
                );
              }
            : null,
      ),
    );
  }
}
