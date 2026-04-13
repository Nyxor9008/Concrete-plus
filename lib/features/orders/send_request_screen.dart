// ============================================================
// send_request_screen.dart
// شاشة إرسال طلب خدمة جديد — متاحة للعميل (client)
// تشمل: اختيار نوع الخدمة، المورد، الموقع (OpenStreetMap)، الملاحظات
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:tiez/data/models/calculation_result.dart';

import '../../core/utils/app_theme.dart';
import '../../data/models/app_user.dart';
import '../../data/models/service_request.dart';
import '../../data/services/request_service.dart';
import '../../data/services/supplier_service.dart';
import '../../providers/auth_provider.dart';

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
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    _mapController?.dispose();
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
  Future<void> _updateLocation(LatLng newLoc, {bool animateZoom = false}) async {
    String address = '${newLoc.latitude.toStringAsFixed(5)}, ${newLoc.longitude.toStringAsFixed(5)}';
    try {
      final placemarks = await placemarkFromCoordinates(newLoc.latitude, newLoc.longitude);
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final List<String> parts = [];
        
        // بناء العنوان بذكاء لتجنب التكرار
        if (p.street != null && p.street!.isNotEmpty && p.street != 'Unnamed Road') {
          parts.add(p.street!);
        }
        if (p.subLocality != null && p.subLocality!.isNotEmpty && !address.contains(p.subLocality!)) {
          parts.add(p.subLocality!);
        }
        if (p.locality != null && p.locality!.isNotEmpty && !address.contains(p.locality!)) {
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
      _mapController.move(LatLng(newLoc.latitude, newLoc.longitude), _mapController.camera.zoom);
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
        await _updateLocation(LatLng(loc.latitude, loc.longitude), animateZoom: true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('لم يتم العثور على الموقع المطلوب', style: GoogleFonts.cairo()),
          backgroundColor: AppTheme.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  // ── تحديد الموقع الحالي ──────────────────────────────────
  Future<void> _getCurrentLocation() async {
    if (_locating) return; // منع توالي الطلبات عند النقر المتعدد
    
    setState(() => _locating = true);
    try {
      // 1. جلب آخر موقع معروف (استجابة فورية)
      final lastPos = await Geolocator.getLastKnownPosition();
      if (lastPos != null) {
        await _updateLocation(LatLng(lastPos.latitude, lastPos.longitude), animateZoom: true);
      }

      // 2. التحقق من الصلاحيات
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw 'تم رفض الصلاحية';
      }
      
      if (permission == LocationPermission.deniedForever) {
        throw 'الصلاحية مرفوضة نهائياً، يرجى تفعيلها من الإعدادات';
      }

      // 3. جلب الموقع الحالي بدقة متوسطة (أسرع بكثير من العالية)
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 8), // مهلة زمنية لعدم التعليق
      );
      
      await _updateLocation(LatLng(pos.latitude, pos.longitude), animateZoom: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$e', style: GoogleFonts.cairo()),
          backgroundColor: AppTheme.error,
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
        content: Text('يرجى اختيار المورد أولاً', style: GoogleFonts.cairo()),
        backgroundColor: AppTheme.error,
      ));
      return;
    }

    setState(() => _submitting = true);
    try {
      final user = Provider.of<AuthProvider>(context, listen: false).user!;
      final now = DateTime.now();

      final request = ServiceRequest(
        clientId:    user.uid,
        clientName:  user.fullName,
        clientPhone: user.phoneNumber,
        supplierId:  _selectedSupplier!.uid,
        supplierName: _selectedSupplier!.fullName,
        requestType: _selectedType,
        status:      RequestStatus.pending,
        location: RequestLocation(
          latitude:  _selectedLocation.latitude,
          longitude: _selectedLocation.longitude,
          address:   _locationAddress,
        ),
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        // الكميات من الحاسبة إذا توفرت
        concreteVolume: widget.quantities?.concreteWithWaste,
        cementBags:     widget.quantities?.cementBags,
        steelTons:      widget.quantities?.steelTons,
        createdAt: now,
        updatedAt: now,
      );

      await _requestService.createRequest(request);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('✅ تم إرسال طلبك بنجاح!', style: GoogleFonts.cairo()),
        backgroundColor: AppTheme.success,
      ));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('حدث خطأ: $e', style: GoogleFonts.cairo()),
          backgroundColor: AppTheme.error,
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

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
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
                      _buildSectionTitle('🔧 نوع الخدمة', primaryColor),
                      const SizedBox(height: 12),
                      _buildServiceTypeSelector(primaryColor),
                      const SizedBox(height: 24),

                      // 2. المورد
                      _buildSectionTitle('🏢 اختر المورد', primaryColor),
                      const SizedBox(height: 12),
                      _buildSupplierDropdown(theme, primaryColor),
                      const SizedBox(height: 24),

                      // 3. الكميات (من الحاسبة)
                      if (widget.quantities != null) ...[
                        _buildSectionTitle('📊 الكميات المطلوبة', primaryColor),
                        const SizedBox(height: 12),
                        _buildQuantitiesCard(primaryColor),
                        const SizedBox(height: 24),
                      ],

                      // 4. الموقع
                      _buildSectionTitle('📍 موقع المشروع', primaryColor),
                      const SizedBox(height: 12),
                      _buildLocationSection(theme, primaryColor),
                      const SizedBox(height: 24),

                      // 5. الملاحظات
                      _buildSectionTitle('📝 ملاحظات إضافية', primaryColor),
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
      ),
    );
  }

  // ── الرأسية ───────────────────────────────────────────────
  Widget _buildHeader(Color primaryColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.arrow_forward_ios_rounded,
                  color: primaryColor, size: 18),
            ),
          ),
          const SizedBox(width: 16),
          Text('طلب خدمة جديد',
              style: GoogleFonts.cairo(
                color: primaryColor,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              )),
        ],
      ),
    );
  }

  // ── عنوان القسم ───────────────────────────────────────────
  Widget _buildSectionTitle(String title, Color primaryColor) {
    return Text(title,
        style: GoogleFonts.cairo(
          color: primaryColor,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ));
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
                    ? AppTheme.accent.withOpacity(0.15)
                    : primaryColor.withOpacity(0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.accent
                      : primaryColor.withOpacity(0.1),
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Column(
                children: [
                  Text(type.icon,
                      style: const TextStyle(fontSize: 28)),
                  const SizedBox(height: 8),
                  Text(type.label,
                      style: GoogleFonts.cairo(
                        color: isSelected ? AppTheme.accent : primaryColor,
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 4),
                  Text(type.description,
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
        child: const Center(
            child: CircularProgressIndicator(
                color: AppTheme.accent, strokeWidth: 2)),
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
        child: Text('لا يوجد موردون نشطون حالياً',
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
              ? AppTheme.accent.withOpacity(0.5)
              : theme.dividerColor,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<AppUser>(
          value: _selectedSupplier,
          hint: Text('اختر المورد...',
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
                  style: GoogleFonts.cairo(
                      color: primaryColor, fontSize: 14)),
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
        color: AppTheme.primaryLight.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.primaryLight.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('من الحاسبة الهندسية',
              style: GoogleFonts.cairo(
                color: AppTheme.accent,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: 10),
          Row(
            children: [
              _QuantityChip(
                  icon: '🏗️',
                  value: '${q.concreteWithWaste} م³',
                  label: 'خرسانة', primaryColor: primaryColor),
              const SizedBox(width: 8),
              _QuantityChip(
                  icon: '🏭',
                  value: '${q.cementBags.ceil()} كيس',
                  label: 'أسمنت', primaryColor: primaryColor),
              const SizedBox(width: 8),
              _QuantityChip(
                  icon: '🔩',
                  value: '${q.steelTons} طن',
                  label: 'حديد', primaryColor: primaryColor),
            ],
          ),
        ],
      ),
    );
  }

  // ── قسم الموقع (خريطة + بحث + زر) ─────────────────────────────
  Widget _buildLocationSection(ThemeData theme, Color primaryColor) {
    return Column(
      children: [
        // تفاصيل الموقع المحدد
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
            children: [
              const Icon(Icons.my_location_rounded, color: AppTheme.accent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(_locationAddress,
                    style: GoogleFonts.cairo(
                      color: primaryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    )),
              ),
              GestureDetector(
                onTap: _locating ? null : _getCurrentLocation,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: AppTheme.accent.withOpacity(0.5)),
                  ),
                  child: _locating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(color: AppTheme.accent, strokeWidth: 2))
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                             const Icon(Icons.gps_fixed_rounded, color: AppTheme.accent, size: 14),
                            const SizedBox(width: 4),
                            Text('تحديث موقعي',
                                style: GoogleFonts.cairo(
                                  color: AppTheme.accent,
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

        // الخريطة الأساسية (باستخدام FlutterMap لتجنب مشاكل مفتاح Google Maps)
        ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(14)),
          child: SizedBox(
            height: 300,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _selectedLocation,
                initialZoom: 14.0,
                onTap: (tapPosition, point) {
                  _updateLocation(LatLng(point.latitude, point.longitude));
                },
              ),
              children: [
                TileLayer(
                  // استخدام روابط خرائط جوجل (القمر الصناعي الهجين) لضمان رؤية حقيقية وواضحة
                  urlTemplate: 'https://mt1.google.com/vt/lyrs=y&x={x}&y={y}&z={z}',
                  userAgentPackageName: 'com.example.tiez',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(_selectedLocation.latitude, _selectedLocation.longitude),
                      width: 60,
                      height: 60,
                      child: const Column(
                        children: [
                          Icon(
                            Icons.location_on_rounded,
                            color: Colors.red,
                            size: 45,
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

        // إرشاد للمستخدم
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('يمكنك سحب الخريطة والضغط على أي نقطة لاختيار الموقع بدقة',
              style: GoogleFonts.cairo(
                color: primaryColor.withOpacity(0.4),
                fontSize: 11,
              )),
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
        hintText: 'اكتب أي تفاصيل إضافية عن طلبك...',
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
          borderSide:
              BorderSide(color: theme.dividerColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.accent),
        ),
      ),
    );
  }

  // ── زر الإرسال ───────────────────────────────────────────
  Widget _buildSubmitButton() {
    return GestureDetector(
      onTap: _submitting ? null : _submitRequest,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _submitting
                ? [Colors.grey.shade700, Colors.grey.shade800]
                : [AppTheme.accent, const Color(0xFFFFB347)],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: _submitting
              ? []
              : [
                  BoxShadow(
                    color: AppTheme.accent.withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: Center(
          child: _submitting
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.send_rounded,
                        color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text('إرسال الطلب',
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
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
      {required this.icon, required this.value, required this.label, required this.primaryColor});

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
                  color: AppTheme.accent,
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
