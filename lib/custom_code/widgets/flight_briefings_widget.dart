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

class FlightBriefingsWidget extends StatefulWidget {
  const FlightBriefingsWidget({
    super.key,
    this.width,
    this.height,
    this.onTakeoffBriefTap,
    this.onLandingBriefTap,
  });

  final double? width;
  final double? height;

  final Future<dynamic> Function()? onTakeoffBriefTap;
  final Future<dynamic> Function()? onLandingBriefTap;

  @override
  State<FlightBriefingsWidget> createState() => _FlightBriefingsWidgetState();
}

class _FlightBriefingsWidgetState extends State<FlightBriefingsWidget> {
  // RevenueCat Config (A320 System Pro)
  static const String _kAppleApiKey = 'appl_pzUwWkQlJFAlmquppGRBDmYJRLz';
  static const String _kProEntitlementId = 'a320_system_pro';
  static const String _kDefaultLifetimePackageId = '\u0024rc_lifetime';
  static const String _kDirectProductId = 'com.a320systempro.lifetime';

  // Design Palette
  static const Color _kBgColor = Color(0xFF0A192F);
  static const Color _kCardColor = Color(0xFF112240);
  static const Color _kCardElevated = Color(0xFF172D52);
  static const Color _kBorderSlate = Color(0xFF233A61);
  static const Color _kTakeoffAccent = Color(0xFF38BDF8);
  static const Color _kLandingAccent = Color(0xFF10B981);
  static const Color _kTextPrimary = Colors.white;
  static const Color _kTextSecondary = Color(0xFF94A3B8);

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
          ? _kLandingAccent
          : isError
              ? const Color(0xFFFF5252)
              : _kTextPrimary;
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
  // ACCESS GATING (BOTH BRIEFINGS REQUIRE PRO)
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

  Future<void> _handleProtectedBriefTap({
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
      barrierColor: const Color(0xB8040B16),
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
                      color: _kCardColor,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: _kBorderSlate),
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
                              color: _kCardElevated,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _kBorderSlate),
                            ),
                            child: const Icon(
                              Icons.lock_outline_rounded,
                              color: _kTextPrimary,
                              size: 22,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _kTextPrimary,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _kTextSecondary,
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
                              foregroundColor: _kBgColor,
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
                            foregroundColor: _kTextSecondary,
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
      color: _kBgColor,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _showPaywall
                  ? KeyedSubtree(
                      key: const ValueKey('briefings_paywall'),
                      child: _buildPaywallScreen(),
                    )
                  : KeyedSubtree(
                      key: const ValueKey('briefings_menu'),
                      child: _buildBriefingsScreen(),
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
                        color: _kCardColor.withAlpha(245),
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
                                color: _kTextPrimary,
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
  // BRIEFINGS MENU SCREEN
  // ===========================================================================
  Widget _buildBriefingsScreen() {
    return SafeArea(
      child: CustomScrollView(
        physics: const ClampingScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Section
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _kTakeoffAccent.withAlpha(38),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.record_voice_over_rounded,
                          color: _kTakeoffAccent,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Standard Operating Procedures',
                              style: TextStyle(
                                color: _kTakeoffAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Flight Briefings',
                              style: TextStyle(
                                color: _kTextPrimary,
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Select the briefing phase. Review standard callouts, routing, and emergency contingency plans.',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Takeoff Briefing Card (PRO)
                  _buildBriefCard(
                    title: 'Takeoff Briefing',
                    subtitle:
                        'Review departure routing, thrust settings, and engine-out procedures (V1 cuts).',
                    icon: Icons.flight_takeoff_rounded,
                    accentColor: _kTakeoffAccent,
                    onTap: () => _handleProtectedBriefTap(
                      title: 'Takeoff Briefing',
                      description:
                          'Unlock structured A320 departure briefings covering thrust settings, SID threats, and V1 engine-out contingencies.',
                      action: widget.onTakeoffBriefTap,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Landing Briefing Card (PRO)
                  _buildBriefCard(
                    title: 'Landing Briefing',
                    subtitle:
                        'Review approach type, minimums, autobrake settings, and go-around logic.',
                    icon: Icons.flight_land_rounded,
                    accentColor: _kLandingAccent,
                    onTap: () => _handleProtectedBriefTap(
                      title: 'Landing Briefing',
                      description:
                          'Unlock complete A320 approach & landing briefings with minimums, autobrake selection, and go-around callouts.',
                      action: widget.onLandingBriefTap,
                    ),
                  ),

                  if (!_isPro) ...[
                    const Spacer(),
                    const SizedBox(height: 24),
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
                                  color: _kTextSecondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _isRestoring
                                      ? 'Restoring...'
                                      : 'Restore Purchase',
                                  style: const TextStyle(
                                    color: _kTextSecondary,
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBriefCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required Future<dynamic> Function() onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _kCardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withAlpha(14),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(51),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          splashColor: accentColor.withAlpha(26),
          highlightColor: accentColor.withAlpha(14),
          onTap: () async {
            await onTap();
          },
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: accentColor.withAlpha(38),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: accentColor,
                    size: 36,
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.white.withAlpha(153),
                          fontSize: 13,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white.withAlpha(77),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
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
                                      color: _kCardColor,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: _kBorderSlate),
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      color: _kTextSecondary,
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
                                color: _kCardColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: _kBorderSlate),
                              ),
                              child: const Icon(
                                Icons.flight,
                                color: _kTakeoffAccent,
                                size: 26,
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'A320 System Pro',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _kTextPrimary,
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
                              color: _kTextSecondary,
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
                                  'Complete Takeoff & Landing SOP Briefings',
                                ),
                                const SizedBox(height: 14),
                                _buildPaywallFeatureLine(
                                  'All 12 A320 ATA System Limitations references',
                                ),
                                const SizedBox(height: 14),
                                _buildPaywallFeatureLine(
                                  'Visual Systems Guide & A320 schematics',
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
                                color: _kCardColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: _kBorderSlate),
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
                                            color: _kTextPrimary,
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        SizedBox(height: 3),
                                        Text(
                                          'One-time purchase • No subscription',
                                          style: TextStyle(
                                            color: _kTextSecondary,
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
                                          _kTextSecondary,
                                        ),
                                      ),
                                    )
                                  else if (_livePriceString != null)
                                    Text(
                                      _livePriceString!,
                                      style: const TextStyle(
                                        color: _kTextPrimary,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    )
                                  else
                                    const Text(
                                      'Once',
                                      style: TextStyle(
                                        color: _kTextSecondary,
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
                                foregroundColor: _kBgColor,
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
                                          _kBgColor,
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
                                        color: _kTextSecondary,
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
            color: _kCardColor,
            shape: BoxShape.circle,
            border: Border.all(color: _kBorderSlate),
          ),
          child: const Icon(
            Icons.check_rounded,
            color: _kTakeoffAccent,
            size: 13,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: _kTextPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}
