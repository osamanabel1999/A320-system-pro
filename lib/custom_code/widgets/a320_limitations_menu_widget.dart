// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class A320LimitationsMenuWidget extends StatefulWidget {
  const A320LimitationsMenuWidget({
    super.key,
    this.width,
    this.height,
    this.onAircraftGeneralTap,
    this.onEnginesTap,
    this.onFuelTap,
    this.onElectricalTap,
    this.onAirBleedTap,
    this.onAutoFlightTap,
    this.onFlightControlsTap,
    this.onLandingGearTap,
    this.onIceProtectionTap,
    this.onOxygenTap,
    this.onSurveillanceTap,
    this.onApuTap,
  });

  final double? width;
  final double? height;
  final Future<dynamic> Function()? onAircraftGeneralTap;
  final Future<dynamic> Function()? onEnginesTap;
  final Future<dynamic> Function()? onFuelTap;
  final Future<dynamic> Function()? onElectricalTap;
  final Future<dynamic> Function()? onAirBleedTap;
  final Future<dynamic> Function()? onAutoFlightTap;
  final Future<dynamic> Function()? onFlightControlsTap;
  final Future<dynamic> Function()? onLandingGearTap;
  final Future<dynamic> Function()? onIceProtectionTap;
  final Future<dynamic> Function()? onOxygenTap;
  final Future<dynamic> Function()? onSurveillanceTap;
  final Future<dynamic> Function()? onApuTap;

  @override
  A320LimitationsMenuWidgetState createState() =>
      A320LimitationsMenuWidgetState();
}

class A320LimitationsMenuWidgetState extends State<A320LimitationsMenuWidget> {
  // RevenueCat Config (A320 System Pro)
  static const String _kAppleApiKey = 'appl_pzUwWkQlJFAlmquppGRBDmYJRLz';
  static const String _kProEntitlementId = 'a320_system_pro';
  static const String _kDefaultLifetimePackageId = '\u0024rc_lifetime';
  static const String _kDirectProductId = 'com.a320systempro.lifetime';

  // --- Professional Modern Dark Theme Colors ---
  static const Color gradientTop = Color(0xFF0A1924);
  static const Color gradientBottom = Color(0xFF0F172A);
  static const Color cardBg = Color(0xFF1A2634);
  static const Color cardBorder = Color(0xFF2C3E50);
  static const Color accentCyan = Color(0xFF4DD0E1);
  static const Color textMain = Color(0xFFF8FAFC);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color successTeal = Color(0xFF34D399);

  // Persist confirmed purchase across widget rebuilds in session
  static bool _sessionProConfirmed = false;

  // Navigation & Pending Action
  bool _showPaywall = false;
  Future<dynamic> Function()? _pendingAction;

  // RevenueCat State
  bool _isPro = _sessionProConfirmed;
  bool _listenerAttached = false;
  bool _isLoadingOfferings = false;
  bool _isPurchasing = false;
  bool _isRestoring = false;
  Package? _lifetimePackage;
  StoreProduct? _directProduct;
  String? _livePriceString;
  String? _lastLoadError;

  // Toast State
  String? _toastMessage;
  Color _toastAccent = Colors.white;
  IconData _toastIcon = Icons.info_outline_rounded;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    _initRevenueCatCheck();
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    if (_listenerAttached && !kIsWeb) {
      try {
        Purchases.removeCustomerInfoUpdateListener(_onCustomerInfoUpdated);
      } catch (_) {}
      _listenerAttached = false;
    }
    super.dispose();
  }

  // ===========================================================================
  // REVENUECAT SYNC & BULLETPROOF UNLOCK
  // ===========================================================================
  bool _hasProAccess(CustomerInfo info) {
    if (info.entitlements.active.containsKey(_kProEntitlementId)) {
      return true;
    }
    if (info.entitlements.active.isNotEmpty) {
      return true;
    }
    final String? loadedProductId =
        _lifetimePackage?.storeProduct.identifier ?? _directProduct?.identifier;
    if (info.allPurchasedProductIdentifiers.contains(_kDirectProductId) ||
        (loadedProductId != null &&
            info.allPurchasedProductIdentifiers.contains(loadedProductId))) {
      return true;
    }
    for (final StoreTransaction tx in info.nonSubscriptionTransactions) {
      if (tx.productIdentifier == _kDirectProductId ||
          (loadedProductId != null &&
              tx.productIdentifier == loadedProductId)) {
        return true;
      }
    }
    return false;
  }

  CustomerInfo? _extractCustomerInfo(dynamic result) {
    if (result is CustomerInfo) {
      return result;
    }
    try {
      final dynamic info = result.customerInfo;
      if (info is CustomerInfo) {
        return info;
      }
    } catch (_) {}
    return null;
  }

  void _onCustomerInfoUpdated(CustomerInfo info) {
    final bool hasPro = _hasProAccess(info);
    if (hasPro) {
      _sessionProConfirmed = true;
    }
    if (!mounted) return;
    if (hasPro || !_sessionProConfirmed) {
      if (_isPro != hasPro) {
        setState(() => _isPro = hasPro);
      }
    }
  }

  Future<void> _unlockProAccess({required String message}) async {
    _sessionProConfirmed = true;
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    final Future<dynamic> Function()? nextAction =
        _showPaywall ? _pendingAction : null;
    setState(() {
      _isPro = true;
      _showPaywall = false;
      _pendingAction = null;
    });
    _showToast(message, isSuccess: true);
    if (nextAction != null) {
      await nextAction();
    }
  }

  Future<bool> _ensureConfigured() async {
    if (kIsWeb) return false;
    try {
      final bool configured = await Purchases.isConfigured;
      if (!configured) {
        await Purchases.configure(PurchasesConfiguration(_kAppleApiKey));
      }
      if (!_listenerAttached) {
        Purchases.addCustomerInfoUpdateListener(_onCustomerInfoUpdated);
        _listenerAttached = true;
      }
      return true;
    } catch (e) {
      _lastLoadError = 'Config error: $e';
      return false;
    }
  }

  Future<void> _initRevenueCatCheck() async {
    if (kIsWeb) return;
    if (!await _ensureConfigured()) return;
    await Future.wait([
      _refreshEntitlementStatus(forceFresh: true),
      _loadLifetimeOffering(),
    ]);
  }

  Future<bool> _refreshEntitlementStatus({bool forceFresh = false}) async {
    if (!await _ensureConfigured()) return _isPro;
    try {
      if (forceFresh) {
        try {
          await Purchases.invalidateCustomerInfoCache();
        } catch (_) {}
      }
      final CustomerInfo info = await Purchases.getCustomerInfo();
      final bool hasPro = _hasProAccess(info);
      if (hasPro) {
        _sessionProConfirmed = true;
      }
      if (mounted && (hasPro || !_sessionProConfirmed)) {
        setState(() => _isPro = hasPro);
      }
      return hasPro || _sessionProConfirmed;
    } catch (_) {
      return _isPro;
    }
  }

  Future<void> _loadLifetimeOffering() async {
    if (!await _ensureConfigured()) return;
    if (mounted) {
      setState(() {
        _isLoadingOfferings = true;
        _lastLoadError = null;
      });
    }
    try {
      final Offerings offerings = await Purchases.getOfferings();
      final Offering? targetOffering = offerings.current ??
          offerings.getOffering('default') ??
          (offerings.all.values.isNotEmpty ? offerings.all.values.first : null);

      if (targetOffering != null) {
        final Package? pkg = targetOffering.lifetime ??
            targetOffering.getPackage(_kDefaultLifetimePackageId) ??
            (targetOffering.availablePackages.isNotEmpty
                ? targetOffering.availablePackages.first
                : null);

        if (pkg != null && mounted) {
          setState(() {
            _lifetimePackage = pkg;
            _livePriceString = pkg.storeProduct.priceString;
            _lastLoadError = null;
          });
          return;
        }
      }

      final List<StoreProduct> directProducts = await Purchases.getProducts(
        [_kDirectProductId],
        productCategory: ProductCategory.nonSubscription,
      );

      if (directProducts.isNotEmpty && mounted) {
        setState(() {
          _directProduct = directProducts.first;
          _livePriceString = directProducts.first.priceString;
          _lastLoadError = null;
        });
        return;
      }

      _lastLoadError = 'Apple returned 0 products for $_kDirectProductId';
    } on PlatformException catch (e) {
      final String detail = e.message ?? e.details?.toString() ?? 'Load error';
      _lastLoadError = 'RC [${e.code}]: $detail';
    } catch (e) {
      _lastLoadError = 'Load error: $e';
    } finally {
      if (mounted) {
        setState(() => _isLoadingOfferings = false);
      }
    }
  }

  Future<void> _handlePurchaseLifetime() async {
    if (_isPurchasing || _isRestoring) return;
    if (kIsWeb) {
      _showToast('Purchases are available on iOS devices.');
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isPurchasing = true);

    try {
      if (_lifetimePackage == null && _directProduct == null) {
        await _loadLifetimeOffering();
      }
      final Package? pkg = _lifetimePackage;
      final StoreProduct? direct = _directProduct;

      if (pkg == null && direct == null) {
        if (mounted) {
          _showToast(
            _lastLoadError ??
                'Unable to load product right now. Please try again.',
            isError: true,
          );
        }
        return;
      }

      final dynamic purchaseResult = (pkg != null)
          ? await Purchases.purchasePackage(pkg)
          : await Purchases.purchaseStoreProduct(direct!);

      final CustomerInfo? directInfo = _extractCustomerInfo(purchaseResult);
      bool hasPro = directInfo != null && _hasProAccess(directInfo);
      if (!hasPro) {
        hasPro = await _refreshEntitlementStatus(forceFresh: true);
      }

      await _unlockProAccess(
        message: 'Lifetime Pro unlocked. Welcome aboard.',
      );
    } on PlatformException catch (e) {
      final PurchasesErrorCode code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.productAlreadyPurchasedError) {
        try {
          await Purchases.invalidateCustomerInfoCache();
        } catch (_) {}
        try {
          final CustomerInfo restoredInfo = await Purchases.restorePurchases();
          if (_hasProAccess(restoredInfo)) {
            await _unlockProAccess(
              message: 'Purchase restored. Full access unlocked.',
            );
            return;
          }
        } catch (_) {}
      }
      if (code != PurchasesErrorCode.purchaseCancelledError && mounted) {
        final String errMsg = e.message ?? 'Please try again.';
        _showToast('Purchase error [${e.code}]: $errMsg', isError: true);
      }
    } catch (e) {
      if (mounted) {
        _showToast('Error: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isPurchasing = false);
      }
    }
  }

  Future<void> _handleRestorePurchases() async {
    if (_isRestoring || _isPurchasing) return;
    if (kIsWeb) {
      _showToast('Restore is available on iOS devices.');
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => _isRestoring = true);

    try {
      if (!await _ensureConfigured()) return;
      try {
        await Purchases.invalidateCustomerInfoCache();
      } catch (_) {}

      final CustomerInfo info = await Purchases.restorePurchases();
      final bool hasPro = _hasProAccess(info);
      if (!mounted) return;

      if (hasPro) {
        await _unlockProAccess(
          message: 'Purchase restored. Full access unlocked.',
        );
      } else {
        _showToast('No previous purchase found for this account.');
      }
    } catch (_) {
      if (mounted) {
        _showToast(
          'Restore failed. Check your connection and try again.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRestoring = false);
      }
    }
  }

  void _showToast(
    String message, {
    bool isSuccess = false,
    bool isError = false,
  }) {
    _toastTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _toastMessage = message;
      _toastAccent = isSuccess
          ? successTeal
          : isError
              ? const Color(0xFFFF5252)
              : textMain;
      _toastIcon = isSuccess
          ? Icons.check_circle_outline_rounded
          : isError
              ? Icons.error_outline_rounded
              : Icons.info_outline_rounded;
    });
    _toastTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _toastMessage = null);
      }
    });
  }

  // ===========================================================================
  // ACCESS GATING (ALL 12 LIMITATION SECTIONS REQUIRE PRO)
  // ===========================================================================
  void _openPaywall({Future<dynamic> Function()? pendingAction}) {
    if (pendingAction != null) {
      _pendingAction = pendingAction;
    }
    if (_livePriceString == null && !_isLoadingOfferings && !kIsWeb) {
      _loadLifetimeOffering();
    }
    setState(() => _showPaywall = true);
  }

  Future<void> _handleProtectedLimitationTap({
    required String title,
    required String description,
    required Future<dynamic> Function()? action,
  }) async {
    if (_isPro || _sessionProConfirmed) {
      if (action != null) {
        await action();
      }
      return;
    }

    if (_livePriceString == null && !_isLoadingOfferings && !kIsWeb) {
      _loadLifetimeOffering();
    }

    HapticFeedback.lightImpact();
    _pendingAction = action;
    await _showUnlockPromptDialog(
      title: title,
      description: description,
      action: action,
    );
  }

  Future<void> _showUnlockPromptDialog({
    required String title,
    required String description,
    required Future<dynamic> Function()? action,
  }) async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Unlock Pro',
      barrierColor: const Color(0xB8040B14),
      transitionDuration: const Duration(milliseconds: 210),
      pageBuilder: (dialogContext, anim1, anim2) {
        return BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: cardBorder),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x99000000),
                          blurRadius: 32,
                          offset: Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: gradientTop,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: cardBorder),
                            ),
                            child: const Icon(
                              Icons.lock_outline_rounded,
                              color: textMain,
                              size: 22,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: textMain,
                            fontSize: 18.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: textMuted,
                            fontSize: 13.5,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(dialogContext).pop();
                              _openPaywall(pendingAction: action);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: gradientTop,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: const Text(
                              'Unlock Now',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          style: TextButton.styleFrom(
                            foregroundColor: textMuted,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          child: const Text(
                            'Not Now',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (ctx, anim, secondaryAnim, child) {
        final CurvedAnimation curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  // ===========================================================================
  // ROOT BUILD
  // ===========================================================================
  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width ?? double.infinity,
      height: widget.height ?? double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [gradientTop, gradientBottom],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _showPaywall
                  ? KeyedSubtree(
                      key: const ValueKey('limitations_paywall'),
                      child: _buildPaywallScreen(),
                    )
                  : KeyedSubtree(
                      key: const ValueKey('limitations_menu'),
                      child: _buildLimitationsMenu(),
                    ),
            ),
          ),
          if (_toastMessage != null)
            Positioned(
              left: 20,
              right: 20,
              top: MediaQuery.of(context).padding.top + 12,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: cardBg.withAlpha(245),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: _toastAccent.withAlpha(105),
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x66000000),
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_toastIcon, color: _toastAccent, size: 18),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              _toastMessage!,
                              style: const TextStyle(
                                color: textMain,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // LIMITATIONS MENU SCREEN
  // ===========================================================================
  Widget _buildLimitationsMenu() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          _buildMenuCard(
            title: 'AIRCRAFT GENERAL',
            icon: Icons.airplanemode_active,
            onTap: () => _handleProtectedLimitationTap(
              title: 'Aircraft General Limitations',
              description:
                  'Unlock certified structural weights, flight envelope speeds, wind limits, and runway slope boundaries.',
              action: widget.onAircraftGeneralTap,
            ),
          ),
          const SizedBox(height: 12),
          _buildMenuCard(
            title: 'ENGINES',
            icon: Icons.settings_suggest,
            onTap: () => _handleProtectedLimitationTap(
              title: 'Engine Limitations',
              description:
                  'Unlock EGT limits, N1/N2 maximums, oil temperature and pressure margins, and starter duty cycles.',
              action: widget.onEnginesTap,
            ),
          ),
          const SizedBox(height: 12),
          _buildMenuCard(
            title: 'FUEL',
            icon: Icons.local_gas_station,
            onTap: () => _handleProtectedLimitationTap(
              title: 'Fuel Limitations',
              description:
                  'Unlock fuel temperature limits, wing tank imbalance margins, and minimum takeoff fuel requirements.',
              action: widget.onFuelTap,
            ),
          ),
          const SizedBox(height: 12),
          _buildMenuCard(
            title: 'ELECTRICAL SYSTEM',
            icon: Icons.bolt,
            onTap: () => _handleProtectedLimitationTap(
              title: 'Electrical System Limitations',
              description:
                  'Unlock IDG, APU generator, TR, and battery voltage & load limitations for normal and abnormal operations.',
              action: widget.onElectricalTap,
            ),
          ),
          const SizedBox(height: 12),
          _buildMenuCard(
            title: 'AIR BLEED',
            icon: Icons.air,
            onTap: () => _handleProtectedLimitationTap(
              title: 'Air Bleed & Pressurization',
              description:
                  'Unlock cabin differential pressure limits, bleed operating envelopes, and pack usage restrictions.',
              action: widget.onAirBleedTap,
            ),
          ),
          const SizedBox(height: 12),
          _buildMenuCard(
            title: 'AUTO FLIGHT & FMGS',
            icon: Icons.alt_route,
            onTap: () => _handleProtectedLimitationTap(
              title: 'Auto Flight & FMGS Limitations',
              description:
                  'Unlock autopilot minimum engagement heights, autoland wind limits, and CAT II/III operating criteria.',
              action: widget.onAutoFlightTap,
            ),
          ),
          const SizedBox(height: 12),
          _buildMenuCard(
            title: 'FLIGHT CONTROLS',
            icon: Icons.gamepad,
            onTap: () => _handleProtectedLimitationTap(
              title: 'Flight Controls Limitations',
              description:
                  'Unlock VFE flap/slat operating speeds, speedbrake restrictions, and flight control law envelopes.',
              action: widget.onFlightControlsTap,
            ),
          ),
          const SizedBox(height: 12),
          _buildMenuCard(
            title: 'LANDING GEAR',
            icon: Icons.flight_land,
            onTap: () => _handleProtectedLimitationTap(
              title: 'Landing Gear Limitations',
              description:
                  'Unlock VLO/VLE gear speeds, maximum tire speed, brake temperature limits, and nosewheel steering angles.',
              action: widget.onLandingGearTap,
            ),
          ),
          const SizedBox(height: 12),
          _buildMenuCard(
            title: 'ICE AND RAIN PROTECTION',
            icon: Icons.ac_unit,
            onTap: () => _handleProtectedLimitationTap(
              title: 'Ice & Rain Protection',
              description:
                  'Unlock engine and wing anti-ice operating rules, icing conditions criteria, and wiper speed limits.',
              action: widget.onIceProtectionTap,
            ),
          ),
          const SizedBox(height: 12),
          _buildMenuCard(
            title: 'OXYGEN',
            icon: Icons.bubble_chart,
            onTap: () => _handleProtectedLimitationTap(
              title: 'Oxygen System Limitations',
              description:
                  'Unlock minimum flight crew oxygen cylinder pressures and regulatory dispatch requirements.',
              action: widget.onOxygenTap,
            ),
          ),
          const SizedBox(height: 12),
          _buildMenuCard(
            title: 'SURVEILLANCE',
            icon: Icons.radar,
            onTap: () => _handleProtectedLimitationTap(
              title: 'Surveillance Limitations',
              description:
                  'Unlock weather radar, TCAS, EGPWS/TAWS, and predictive windshear operating limitations.',
              action: widget.onSurveillanceTap,
            ),
          ),
          const SizedBox(height: 12),
          _buildMenuCard(
            title: 'APU',
            icon: Icons.power,
            onTap: () => _handleProtectedLimitationTap(
              title: 'APU Limitations',
              description:
                  'Unlock APU starter cycles, maximum EGT, electrical and bleed altitude envelopes, and battery start limits.',
              action: widget.onApuTap,
            ),
          ),
          if (!_isPro) ...[
            const SizedBox(height: 20),
            Center(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _isRestoring ? null : _handleRestorePurchases,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.restore_rounded,
                          size: 15,
                          color: textMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _isRestoring ? 'Restoring...' : 'Restore Purchase',
                          style: const TextStyle(
                            color: textMuted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ===========================================================================
  // CLEAN MINIMALIST PAYWALL SCREEN (NO PRIVACY / TERMS / CONTACT)
  // ===========================================================================
  Widget _buildPaywallScreen() {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bool isTablet = constraints.maxWidth >= 650;
          return CustomScrollView(
            physics: const ClampingScrollPhysics(),
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    isTablet ? 36 : 24,
                    12,
                    isTablet ? 36 : 24,
                    20,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Close Button
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () =>
                                      setState(() => _showPaywall = false),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: cardBg,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: cardBorder),
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      color: textMuted,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const Spacer(flex: 2),

                          // App Mark & Clean Headline
                          Center(
                            child: Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: cardBg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: cardBorder),
                              ),
                              child: const Icon(
                                Icons.flight,
                                color: accentCyan,
                                size: 26,
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'A320 System Pro',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: textMain,
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Pay once. Own it forever.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: textMuted,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),

                          const SizedBox(height: 30),

                          // 5 Authentic Features
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Column(
                              children: [
                                _buildPaywallFeatureLine(
                                  'All 12 A320 ATA System Limitations references',
                                ),
                                const SizedBox(height: 14),
                                _buildPaywallFeatureLine(
                                  'Visual Systems Guide & A320 schematics',
                                ),
                                const SizedBox(height: 14),
                                _buildPaywallFeatureLine(
                                  'Complete Systems Study Guide & technical notes',
                                ),
                                const SizedBox(height: 14),
                                _buildPaywallFeatureLine(
                                  'Virtual Flight Deck Trainer & Cockpit Overview',
                                ),
                                const SizedBox(height: 14),
                                _buildPaywallFeatureLine(
                                  'Type Rating Exam bank — all updates free',
                                ),
                              ],
                            ),
                          ),

                          const Spacer(flex: 3),
                          const SizedBox(height: 26),

                          // Lifetime Price Strip
                          InkWell(
                            onTap: (_livePriceString == null &&
                                    !_isLoadingOfferings &&
                                    !kIsWeb)
                                ? _loadLifetimeOffering
                                : null,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 16,
                              ),
                              decoration: BoxDecoration(
                                color: cardBg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: cardBorder),
                              ),
                              child: Row(
                                children: [
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Lifetime Access',
                                          style: TextStyle(
                                            color: textMain,
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        SizedBox(height: 3),
                                        Text(
                                          'One-time purchase • No subscription',
                                          style: TextStyle(
                                            color: textMuted,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  if (_isLoadingOfferings)
                                    const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          textMuted,
                                        ),
                                      ),
                                    )
                                  else if (_livePriceString != null)
                                    Text(
                                      _livePriceString!,
                                      style: const TextStyle(
                                        color: textMain,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    )
                                  else
                                    const Text(
                                      'Once',
                                      style: TextStyle(
                                        color: textMuted,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 14),

                          // Crisp Pure-White Primary CTA Button
                          SizedBox(
                            height: 54,
                            child: ElevatedButton(
                              onPressed: _isPurchasing
                                  ? null
                                  : _handlePurchaseLifetime,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                disabledBackgroundColor:
                                    const Color(0xCCFFFFFF),
                                foregroundColor: gradientTop,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              child: _isPurchasing
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          gradientTop,
                                        ),
                                      ),
                                    )
                                  : Text(
                                      _livePriceString != null
                                          ? 'Unlock Lifetime • $_livePriceString'
                                          : 'Unlock Lifetime',
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),

                          if (!_isPro) ...[
                            const SizedBox(height: 16),
                            Center(
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: _isRestoring
                                      ? null
                                      : _handleRestorePurchases,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    child: Text(
                                      _isRestoring
                                          ? 'Restoring...'
                                          : 'Restore Purchase',
                                      style: const TextStyle(
                                        color: textMuted,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPaywallFeatureLine(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: cardBg,
            shape: BoxShape.circle,
            border: Border.all(color: cardBorder),
          ),
          child: const Icon(
            Icons.check_rounded,
            color: accentCyan,
            size: 13,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: textMain,
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // UI HELPER METHODS
  // ===========================================================================
  Widget _buildHeader() {
    return Column(
      children: [
        const Text(
          'A320 LIMITATIONS',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: textMain,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 60,
          height: 3,
          decoration: BoxDecoration(
            color: accentCyan,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuCard({
    required String title,
    required IconData icon,
    required Future<dynamic> Function() onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          await onTap();
        },
        borderRadius: BorderRadius.circular(12.0),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: cardBorder, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(38),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: accentCyan,
                size: 20,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: textMain,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: textMuted,
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
