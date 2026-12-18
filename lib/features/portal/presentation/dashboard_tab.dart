import 'package:flutter/material.dart';

import '../../../core/app_config/app_config_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import 'antenna_location_picker.dart';
import 'portal_controller.dart';
import 'widgets/portal_card.dart';
import 'widgets/home_banner_carousel.dart';
import 'widgets/recharge_sheet.dart';

/// The main landing tab: balance, subscription status, today's usage, and
/// quick actions — mirrors the top section of the website's dashboard.vue.
class DashboardTab extends StatelessWidget {
  final PortalController controller;
  final VoidCallback onGoToPackages;
  final VoidCallback onGoToInvoices;
  final AppConfigController appConfigController;

  const DashboardTab({
    super.key,
    required this.controller,
    required this.onGoToPackages,
    required this.onGoToInvoices,
    required this.appConfigController,
  });

  Future<void> _confirmActivate(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تفعيل الاشتراك'),
        content: const Text(
          'سيتم خصم قيمة الباقة الحالية من رصيدك. هل تريد المتابعة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('تفعيل'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final message = await controller.activateSubscription();
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _captureAntennaLocation(BuildContext context) async {
    final consent = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تحديد موقع الهوائي'),
        content: const Text(
          'اختر موقع الهوائي يدوياً على الخريطة لحفظه لهذا الحساب بهدف مساعدة '
          'فريق الدعم. لا نطلب موقع جهازك ولا نتتبعك في الخلفية. هل توافق؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('أوافق وأختار الموقع'),
          ),
        ],
      ),
    );
    if (consent != true || !context.mounted) return;

    final selected = await Navigator.of(context).push<AntennaMapPoint>(
      MaterialPageRoute(builder: (_) => const AntennaLocationPicker()),
    );
    if (selected == null || !context.mounted) return;

    final message = await controller.saveAntennaLocation(
      latitude: selected.latitude,
      longitude: selected.longitude,
      accuracyMeters: selected.accuracyMeters,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _removeAntennaLocation(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إزالة موقع الهوائي'),
        content: const Text(
          'سيُزال موقع الهوائي من شاشة الدعم فوراً. يُحتفظ به لمدة محدودة '
          'لأغراض الدعم ثم يُحذف نهائياً. هل تريد المتابعة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('إزالة الموقع'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final message = await controller.removeAntennaLocation();
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.isLoading && controller.user == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.loadError != null && controller.user == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.wifi_off_rounded,
                    size: 48,
                    color: AppColors.slate400,
                  ),
                  const SizedBox(height: 12),
                  Text(controller.loadError!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: controller.loadAll,
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.refreshFromSas,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'مرحباً، ${controller.user?.displayName ?? ''}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'إدارة خدماتك من مكان واحد',
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Image.asset(
                    Theme.of(context).brightness == Brightness.dark
                        ? 'assets/images/brand_logo_white.png'
                        : 'assets/images/brand_logo_blue.png',
                    width: 42,
                    height: 42,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        Icon(Icons.wifi_rounded, color: colors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _BalanceCard(controller: controller),
              const SizedBox(height: 16),
              _QuickActions(
                onRecharge: () => showRechargeOptionsSheet(context, controller),
                onPackages: onGoToPackages,
                onInvoices: onGoToInvoices,
                onActivate: () => _confirmActivate(context),
              ),
              const SizedBox(height: 22),
              ListenableBuilder(
                listenable: appConfigController,
                builder: (_, _) => HomeBannerCarousel(
                  banners: appConfigController.config.banners,
                ),
              ),
              if (appConfigController.config.banners.isNotEmpty)
                const SizedBox(height: 20),
              _CurrentPackageCard(
                controller: controller,
                onChangePackage: onGoToPackages,
              ),
              const SizedBox(height: 16),
              _UsageCard(controller: controller),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: controller.antennaLocationLoading
                    ? null
                    : () => _captureAntennaLocation(context),
                icon: controller.antennaLocationLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.location_on_outlined),
                label: Text(
                  controller.antennaLocationLoading
                      ? 'جارٍ حفظ موقع الهوائي…'
                      : controller.antennaLocationSaved
                      ? 'تحديث موقع الهوائي للدعم'
                      : 'تحديد موقع الهوائي للدعم',
                ),
              ),
              if (controller.antennaLocationSaved) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: controller.antennaLocationLoading
                      ? null
                      : () => _removeAntennaLocation(context),
                  icon: const Icon(Icons.location_off_outlined),
                  label: const Text('إزالة موقع الهوائي المحفوظ'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _QuickActions extends StatelessWidget {
  final VoidCallback onRecharge;
  final VoidCallback onPackages;
  final VoidCallback onInvoices;
  final VoidCallback onActivate;

  const _QuickActions({
    required this.onRecharge,
    required this.onPackages,
    required this.onInvoices,
    required this.onActivate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PortalSectionTitle('خدمات سريعة'),
        GridView.count(
          crossAxisCount: 4,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.83,
          children: [
            _QuickAction(
              icon: Icons.add_card_rounded,
              label: 'شحن الرصيد',
              onTap: onRecharge,
            ),
            _QuickAction(
              icon: Icons.wifi_rounded,
              label: 'الباقات',
              onTap: onPackages,
            ),
            _QuickAction(
              icon: Icons.receipt_long_rounded,
              label: 'الفواتير',
              onTap: onInvoices,
            ),
            _QuickAction(
              icon: Icons.power_settings_new_rounded,
              label: 'تفعيل',
              onTap: onActivate,
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 28, color: colors.primary),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.onSurface,
              fontWeight: FontWeight.w800,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final PortalController controller;

  const _BalanceCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    final days = controller.remainingDays;
    final String urgencyLabel;
    if (days <= 3) {
      urgencyLabel = 'حرج';
    } else if (days <= 7) {
      urgencyLabel = 'قريب';
    } else {
      urgencyLabel = 'جيد';
    }

    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'رصيد حساب الإنترنت',
                style: TextStyle(
                  color: colors.onPrimaryContainer.withValues(alpha: 0.75),
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.surface.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$days يوم متبقٍ · $urgencyLabel',
                  style: TextStyle(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'LD ${controller.balance.balance}',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'الرصيد المتاح',
                  style: TextStyle(
                    color: colors.onPrimaryContainer.withValues(alpha: 0.75),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          if (controller.balance.unpaidInvoices > 0) ...[
            const SizedBox(height: 8),
            Text(
              'لديك ${controller.balance.unpaidInvoices} فاتورة غير مدفوعة',
              style: TextStyle(
                color: colors.error,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CurrentPackageCard extends StatelessWidget {
  final PortalController controller;
  final VoidCallback onChangePackage;

  const _CurrentPackageCard({
    required this.controller,
    required this.onChangePackage,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PortalCard(
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: AppGradients.button,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.wifi_rounded, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'باقتك الحالية',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  controller.currentPackageName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (controller.currentPackagePrice > 0)
                  Text(
                    'LD ${controller.currentPackagePrice} / شهرياً',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          TextButton(onPressed: onChangePackage, child: const Text('تغيير')),
        ],
      ),
    );
  }
}

class _UsageCard extends StatelessWidget {
  final PortalController controller;

  const _UsageCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final rx = controller.trafficToday.rxMb;
    final tx = controller.trafficToday.txMb;
    final total = (rx != null && tx != null) ? rx + tx : null;

    return PortalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'استهلاك اليوم',
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _UsageStat(
                label: 'تنزيل',
                value: Formatters.formatGb(rx),
                icon: Icons.arrow_downward_rounded,
              ),
              const SizedBox(width: 12),
              _UsageStat(
                label: 'رفع',
                value: Formatters.formatGb(tx),
                icon: Icons.arrow_upward_rounded,
              ),
              const SizedBox(width: 12),
              _UsageStat(
                label: 'الإجمالي',
                value: Formatters.formatGb(total),
                icon: Icons.data_usage_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UsageStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _UsageStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: colors.primary, size: 18),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
          ),
          Text(
            label,
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
