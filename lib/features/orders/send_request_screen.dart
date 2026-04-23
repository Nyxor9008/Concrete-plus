// ============================================================
// send_request_screen.dart
// شاشة إرسال طلب خدمة جديد — متاحة للعميل (client)
// تشمل: اختيار نوع الخدمة، المورد، الموقع (OpenStreetMap)، الملاحظات
// ============================================================

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:tiez/data/models/calculation_result.dart';

// import '../../core/utils/app_theme.dart';
import '../../data/models/app_user.dart';
import '../../data/models/service_request.dart';
import '../../data/services/request_service.dart';
import '../../data/services/supplier_service.dart';
import '../../providers/auth_provider.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../../core/utils/l10n_helpers.dart';

class SendRequestScreen extends StatefulWidget {
  // كميات اختيارية مُمرَّرة من شاشة الحاسبة
  final MaterialQuantities? quantities;

  const SendRequestScreen({super.key, this.quantities});

  @override
  State<SendRequestScreen> createState() => _SendRequestScreenState();
}

class _SendRequestScreenState extends State<SendRequestScreen> {
  // ── الخدمات ──────────────────────────────────────────────
  final _requestService = RequestService();
  final _supplierService = SupplierService();
  late final MapController _mapController;
  final _notesCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();

  // ── الحالة ───────────────────────────────────────────────
  ServiceRequestType _selectedType = ServiceRequestType.concreteMixing;
  AppUser? _selectedSupplier;
  List<AppUser> _suppliers = [];
  bool _loadingSuppliers = true;
  bool _locating = false;
  bool _submitting = false;

  // الموقع الافتراضي = الرياض
  LatLng _selectedLocation = const LatLng(24.7136, 46.6753);
  String _locationAddress = 'الرياض، المملكة العربية السعودية';

  @override
  initState() {
    super.initState();
    _mapController = MapController();
    _loadSuppliers();

    // تحديد الموقع تلقائياً عند فتح الشاشة
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getCurrentLocation();
    });
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    _searchCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  // ── جلب الموردين النشطين ─────────────────────────────────
  Future<void> _loadSuppliers() async {
    final stream = _supplierService.getActiveSuppliersStream();
    final suppliers = await stream.first;
    if (!mounted) return;
    setState(() {
      _suppliers = suppliers;
      _loadingSuppliers = false;
    });
  }

  // ── تحديث الموقع وترجمة الإحداثيات ───────────────────────
  Future<void> _updateLocation(LatLng newLoc,
      {bool animateZoom = false}) async {
    String address =
        '${newLoc.latitude.toStringAsFixed(5)}, ${newLoc.longitude.toStringAsFixed(5)}';
    try {
      final placemarks =
          await placemarkFromCoordinates(newLoc.latitude, newLoc.longitude);
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final List<String> parts = [];

        // بناء العنوان بذكاء لتجنب التكرار
        if (p.street != null &&
            p.street!.isNotEmpty &&
            p.street != 'Unnamed Road') {
          parts.add(p.street!);
        }
        if (p.subLocality != null &&
            p.subLocality!.isNotEmpty &&
            !address.contains(p.subLocality!)) {
          parts.add(p.subLocality!);
        }
        if (p.locality != null &&
            p.locality!.isNotEmpty &&
            !address.contains(p.locality!)) {
          parts.add(p.locality!);
        }
        if (p.administrativeArea != null && p.administrativeArea!.isNotEmpty) {
          parts.add(p.administrativeArea!);
        }

        if (parts.isNotEmpty) {
          address = parts.toSet().join('، '); // التأكد من الفرادة النهائية
        }
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _selectedLocation = newLoc;
      _locationAddress = address;
    });

    if (animateZoom) {
      _mapController.move(LatLng(newLoc.latitude, newLoc.longitude), 18.0);
    } else {
      _mapController.move(LatLng(newLoc.latitude, newLoc.longitude),
          _mapController.camera.zoom);
    }
  }

  // ── البحث عن موقع بالاسم ──────────────────────────────────
  Future<void> _searchLocation(String query) async {
    if (query.trim().isEmpty) return;
    setState(() => _locating = true);

    // إخفاء لوحة المفاتيح
    FocusScope.of(context).unfocus();

    try {
      final locations = await locationFromAddress(query);
      if (locations.isNotEmpty) {
        final loc = locations.first;
        await _updateLocation(LatLng(loc.latitude, loc.longitude),
            animateZoom: true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppLocalizations.of(context)!.reqLocationNotFound,
              style: GoogleFonts.cairo()),
          backgroundColor: Theme.of(context).colorScheme.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  // ── تحديد الموقع الحالي بدقة عالية ──────────────────────────
  Future<void> _getCurrentLocation() async {
    if (_locating) return;

    setState(() => _locating = true);
    try {
      // 1. التحقق من تفعيل خدمات الموقع
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw AppLocalizations.of(context)!.reqGpsDisabled;
      }

      // 2. التحقق من الصلاحيات
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw AppLocalizations.of(context)!.reqGpsDenied;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw AppLocalizations.of(context)!.reqGpsDeniedForever;
      }

      // 3. جلب الموقع (محاولة جلب آخر موقع معروف أولاً للسرعة)
      final lastPos = await Geolocator.getLastKnownPosition();
      if (lastPos != null) {
        await _updateLocation(LatLng(lastPos.latitude, lastPos.longitude),
            animateZoom: true);
      }

      // 4. جلب الموقع الفعلي مع إعدادات متقدمة
      // نستخدم Timeout معقول ورسالة واضحة للمستخدم
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
          forceLocationManager:
              true, // يقلل مشاكل بعض الأجهزة مع Google Play Services
          timeLimit: const Duration(seconds: 20),
        ),
      ).catchError((e) {
        if (e is TimeoutException) {
          throw AppLocalizations.of(context)!.reqGpsTimeout;
        }
        throw e;
      });

      await _updateLocation(LatLng(pos.latitude, pos.longitude),
          animateZoom: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString(),
              style: GoogleFonts.cairo(fontWeight: FontWeight.w600)),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  // ── إرسال الطلب ──────────────────────────────────────────
  Future<void> _submitRequest() async {
    if (_selectedSupplier == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context)!.reqPleaseSelectSupplier, style: GoogleFonts.cairo()),
        backgroundColor: Theme.of(context).colorScheme.error,
      ));
      return;
    }

    setState(() => _submitting = true);
    try {
      final user = Provider.of<AuthProvider>(context, listen: false).user!;
      final now = DateTime.now();

      final request = ServiceRequest(
        clientId: user.uid,
        clientName: user.fullName,
        clientPhone: user.phoneNumber,
        supplierId: _selectedSupplier!.uid,
        supplierName: _selectedSupplier!.fullName,
        requestType: _selectedType,
        status: RequestStatus.pending,
        location: RequestLocation(
          latitude: _selectedLocation.latitude,
          longitude: _selectedLocation.longitude,
          address: _locationAddress,
        ),
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        // الكميات من الحاسبة إذا توفرت
        concreteVolume: widget.quantities?.concreteWithWaste,
        cementBags: widget.quantities?.cementBags,
        steelTons: widget.quantities?.steelTons,
        createdAt: now,
        updatedAt: now,
      );

      await _requestService.createRequest(request);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context)!.reqSuccess, style: GoogleFonts.cairo()),
        backgroundColor: Theme.of(context).colorScheme.secondary,
      ));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${AppLocalizations.of(context)!.reqError(e.toString())}', style: GoogleFonts.cairo()),
          backgroundColor: Theme.of(context).colorScheme.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.textTheme.bodyLarge?.color ?? Colors.white;

    return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(primaryColor),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. نوع الخدمة
                      _buildSectionTitle(AppLocalizations.of(context)!.reqServiceType, primaryColor),
                      const SizedBox(height: 12),
                      _buildServiceTypeSelector(primaryColor),
                      const SizedBox(height: 24),

                      // 2. المورد
                      _buildSectionTitle(AppLocalizations.of(context)!.reqSelectSupplier, primaryColor),
                      const SizedBox(height: 12),
                      _buildSupplierDropdown(theme, primaryColor),
                      const SizedBox(height: 24),

                      // 3. الكميات (من الحاسبة)
                      if (widget.quantities != null) ...[
                        _buildSectionTitle(AppLocalizations.of(context)!.reqQuantities, primaryColor),
                        const SizedBox(height: 12),
                        _buildQuantitiesCard(primaryColor),
                        const SizedBox(height: 24),
                      ],

                      // 4. الموقع
                      _buildSectionTitle(AppLocalizations.of(context)!.reqProjectLocation, primaryColor),
                      const SizedBox(height: 12),
                      _buildLocationSection(theme, primaryColor),
                      const SizedBox(height: 24),

                      // 5. الملاحظات
                      _buildSectionTitle(AppLocalizations.of(context)!.reqNotes, primaryColor),
                      const SizedBox(height: 12),
                      _buildNotesField(theme, primaryColor),
                      const SizedBox(height: 32),

                      // زر الإرسال
                      _buildSubmitButton(),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
    );
  }

  // ── الرأسية ───────────────────────────────────────────────
  Widget _buildHeader(Color primaryColor) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconBg = isDark ? const Color(0xFF1A3050) : const Color(0xFFE8EEF6);
    final iconColor =
        isDark ? const Color(0xFFD4A017) : const Color(0xFF0F2744);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F1929) : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? const Color(0xFF1A3050) : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.arrow_back_ios_new_rounded,
                    color: iconColor, size: 18),
              ),
            ),
            const SizedBox(width: 14),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child:
                  Icon(Icons.construction_rounded, color: iconColor, size: 18),
            ),
            const SizedBox(width: 10),
            Text(AppLocalizations.of(context)!.reqNewRequest,
                style: GoogleFonts.cairo(
                  color: primaryColor,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                )),
          ],
        ),
      ),
    );
  }

  // ── عنوان القسم ───────────────────────────────────────────
  Widget _buildSectionTitle(String title, Color primaryColor) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor =
        isDark ? const Color(0xFFD4A017) : const Color(0xFF0F2744);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 18,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(title,
              style: GoogleFonts.cairo(
                color: primaryColor,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              )),
        ],
      ),
    );
  }

  // ── اختيار نوع الخدمة ────────────────────────────────────
  Widget _buildServiceTypeSelector(Color primaryColor) {
    return Row(
      children: ServiceRequestType.values.map((type) {
        final isSelected = _selectedType == type;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedType = type),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.only(
                  left: type == ServiceRequestType.values.last ? 0 : 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelected
                    ? Theme.of(context).colorScheme.secondary.withOpacity(0.15)
                    : primaryColor.withOpacity(0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? Theme.of(context).colorScheme.secondary
                      : primaryColor.withOpacity(0.1),
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Column(
                children: [
                  Text(type.icon, style: const TextStyle(fontSize: 28)),
                  const SizedBox(height: 8),
                  Text(localizedServiceTypeLabel(AppLocalizations.of(context)!, type),
                      style: GoogleFonts.cairo(
                        color: isSelected
                            ? Theme.of(context).colorScheme.secondary
                            : primaryColor,
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w400,
                      ),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 4),
                  Text(localizedServiceTypeDesc(AppLocalizations.of(context)!, type),
                      style: GoogleFonts.cairo(
                        color: primaryColor.withOpacity(0.4),
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── اختيار المورد ────────────────────────────────────────
  Widget _buildSupplierDropdown(ThemeData theme, Color primaryColor) {
    if (_loadingSuppliers) {
      return Container(
        height: 60,
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Center(
            child: CircularProgressIndicator(
                color: theme.colorScheme.secondary, strokeWidth: 2)),
      );
    }

    if (_suppliers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Text(AppLocalizations.of(context)!.reqNoSuppliers,
            style: GoogleFonts.cairo(
                color: primaryColor.withOpacity(0.5), fontSize: 13)),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _selectedSupplier != null
              ? Theme.of(context).colorScheme.secondary.withOpacity(0.5)
              : theme.dividerColor,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<AppUser>(
          value: _selectedSupplier,
          hint: Text(AppLocalizations.of(context)!.reqSelectSupplierHint,
              style: GoogleFonts.cairo(
                  color: primaryColor.withOpacity(0.4), fontSize: 14)),
          isExpanded: true,
          dropdownColor: theme.cardColor,
          icon: Icon(Icons.expand_more_rounded,
              color: primaryColor.withOpacity(0.5)),
          items: _suppliers.map((supplier) {
            return DropdownMenuItem(
              value: supplier,
              child: Text(supplier.fullName,
                  style: GoogleFonts.cairo(color: primaryColor, fontSize: 14)),
            );
          }).toList(),
          onChanged: (v) => setState(() => _selectedSupplier = v),
        ),
      ),
    );
  }

  // ── عرض الكميات من الحاسبة ───────────────────────────────
  Widget _buildQuantitiesCard(Color primaryColor) {
    final q = widget.quantities!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppLocalizations.of(context)!.reqFromCalculator,
              style: GoogleFonts.cairo(
                color: Theme.of(context).colorScheme.secondary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: 10),
          Row(
            children: [
              _QuantityChip(
                  icon: '🏗️',
                  value: '${q.concreteWithWaste} ${AppLocalizations.of(context)!.projectsUnitM3}',
                  label: AppLocalizations.of(context)!.reqConcrete,
                  primaryColor: primaryColor),
              const SizedBox(width: 8),
              _QuantityChip(
                  icon: '🏭',
                  value: '${q.cementBags.ceil()} ${AppLocalizations.of(context)!.projectsUnitBag}',
                  label: AppLocalizations.of(context)!.reqCite,
                  primaryColor: primaryColor),
              const SizedBox(width: 8),
              _QuantityChip(
                  icon: '🔩',
                  value: '${q.steelTons} ${AppLocalizations.of(context)!.projectsUnitTon}',
                  label: AppLocalizations.of(context)!.reqSteel,
                  primaryColor: primaryColor),
            ],
          ),
        ],
      ),
    );
  }

  // ── قسم الموقع (خريطة + بحث + زر) ─────────────────────────────
  Widget _buildLocationSection(ThemeData theme, Color primaryColor) {
    final isDark = theme.brightness == Brightness.dark;
    final accentColor =
        isDark ? const Color(0xFFD4A017) : const Color(0xFF0F2744);

    return Column(
      children: [
        // ── شريط البحث عن الموقع ──────────────────────────────
        Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF112235) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? const Color(0xFF1A3050) : const Color(0xFFE2E8F0),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.3 : 0.06),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  style: GoogleFonts.cairo(color: primaryColor, fontSize: 14),
                  onSubmitted: _searchLocation,
                  decoration: InputDecoration(
                    hintText: AppLocalizations.of(context)!.reqSearchLocation,
                    hintStyle: GoogleFonts.cairo(
                      color: primaryColor.withOpacity(0.35),
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: accentColor.withOpacity(0.6),
                      size: 22,
                    ),
                  ),
                ),
              ),
              GestureDetector(
                onTap:
                    _locating ? null : () => _searchLocation(_searchCtrl.text),
                child: Container(
                  margin: const EdgeInsets.only(left: 6, right: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: _locating
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            color: isDark ? Colors.black : Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(
                          Icons.search_rounded,
                          color: isDark ? Colors.black : Colors.white,
                          size: 18,
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // ── شريط معلومات الموقع + زر GPS ─────────────────────
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0C1829) : const Color(0xFFF8FAFC),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            border: Border.all(
              color: isDark ? const Color(0xFF1A3050) : const Color(0xFFE2E8F0),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.location_on_rounded,
                    color: Color(0xFFEF4444), size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _locationAddress,
                  style: GoogleFonts.cairo(
                    color: primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _locating ? null : _getCurrentLocation,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: accentColor.withOpacity(0.4)),
                  ),
                  child: _locating
                      ? SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              color: accentColor, strokeWidth: 2))
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.gps_fixed_rounded,
                                color: accentColor, size: 13),
                            const SizedBox(width: 4),
                            Text(AppLocalizations.of(context)!.reqMyLocation,
                                style: GoogleFonts.cairo(
                                  color: accentColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                )),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),

        // ── الخريطة ─────────────────────────────────────────
        ClipRRect(
          borderRadius:
              const BorderRadius.vertical(bottom: Radius.circular(14)),
          child: SizedBox(
            height: 320,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _selectedLocation,
                initialZoom: 15.0,
                onTap: (tapPosition, point) {
                  _updateLocation(LatLng(point.latitude, point.longitude));
                },
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}&hl=ar',
                  userAgentPackageName: 'com.example.tiez',
                  tileBuilder: isDark
                      ? (context, tileWidget, tile) => ColorFiltered(
                            colorFilter: const ColorFilter.matrix([
                              -0.85,
                              0,
                              0,
                              0,
                              255,
                              0,
                              -0.85,
                              0,
                              0,
                              255,
                              0,
                              0,
                              -0.85,
                              0,
                              255,
                              0,
                              0,
                              0,
                              1,
                              0,
                            ]),
                            child: tileWidget,
                          )
                      : null,
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _selectedLocation,
                      width: 56,
                      height: 56,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444).withOpacity(0.18),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const Icon(
                            Icons.location_on_rounded,
                            color: Color(0xFFEF4444),
                            size: 40,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.touch_app_rounded,
                size: 13, color: primaryColor.withOpacity(0.35)),
            const SizedBox(width: 4),
            Text(
               AppLocalizations.of(context)!.reqMapHint,
              style: GoogleFonts.cairo(
                color: primaryColor.withOpacity(0.4),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── حقل الملاحظات ─────────────────────────────────────────
  Widget _buildNotesField(ThemeData theme, Color primaryColor) {
    return TextField(
      controller: _notesCtrl,
      maxLines: 3,
      style: GoogleFonts.cairo(color: primaryColor, fontSize: 14),
      decoration: InputDecoration(
        hintText: AppLocalizations.of(context)!.reqNotesHint,
        hintStyle: GoogleFonts.cairo(
            color: primaryColor.withOpacity(0.3), fontSize: 14),
        filled: true,
        fillColor: theme.cardColor,
        contentPadding: const EdgeInsets.all(16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: theme.dividerColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              BorderSide(color: Theme.of(context).colorScheme.secondary),
        ),
      ),
    );
  }

  // ── زر الإرسال ───────────────────────────────────────────
  Widget _buildSubmitButton() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final btnColor = isDark ? const Color(0xFFD4A017) : const Color(0xFF0F2744);
    final textColor = isDark ? Colors.black : Colors.white;

    return GestureDetector(
      onTap: _submitting ? null : _submitRequest,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _submitting
                ? [Colors.grey.shade600, Colors.grey.shade700]
                : isDark
                    ? [const Color(0xFFD4A017), const Color(0xFFF0C040)]
                    : [const Color(0xFF0F2744), const Color(0xFF1A3A5C)],
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: _submitting
              ? []
              : [
                  BoxShadow(
                    color: btnColor.withOpacity(0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: Center(
          child: _submitting
              ? SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                      color: textColor, strokeWidth: 2.5))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.send_rounded, color: textColor, size: 20),
                    const SizedBox(width: 10),
                    Text(AppLocalizations.of(context)!.reqSubmit,
                        style: GoogleFonts.cairo(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        )),
                  ],
                ),
        ),
      ),
    );
  }
}

// ── شريحة كمية صغيرة ─────────────────────────────────────────
class _QuantityChip extends StatelessWidget {
  final String icon, value, label;
  final Color primaryColor;
  const _QuantityChip(
      {required this.icon,
      required this.value,
      required this.label,
      required this.primaryColor});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          children: [
            Text(icon, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 2),
            Text(value,
                style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.secondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                )),
            Text(label,
                style: GoogleFonts.cairo(
                  color: primaryColor.withOpacity(0.6),
                  fontSize: 10,
                )),
          ],
        ),
      ),
    );
  }
}
