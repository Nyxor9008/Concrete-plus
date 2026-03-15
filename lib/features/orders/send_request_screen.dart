// ============================================================
// send_request_screen.dart
// شاشة إرسال طلب خدمة جديد — متاحة للعميل (client)
// تشمل: اختيار نوع الخدمة، المورد، الموقع (OpenStreetMap)، الملاحظات
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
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
  final _mapController = MapController();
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
  void initState() {
    super.initState();
    _loadSuppliers();
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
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

  // ── تحديد الموقع الحالي ──────────────────────────────────
  Future<void> _getCurrentLocation() async {
    setState(() => _locating = true);
    try {
      // طلب الإذن
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('يرجى تفعيل صلاحية الموقع من الإعدادات',
                style: GoogleFonts.cairo()),
            backgroundColor: AppTheme.error,
          ));
        }
        return;
      }

      // جلب الموقع
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final newLoc = LatLng(pos.latitude, pos.longitude);

      // تحويل إحداثيات → اسم عنوان
      String address = '${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
      try {
        final placemarks = await placemarkFromCoordinates(
            pos.latitude, pos.longitude);
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final parts = [
            p.subLocality,
            p.locality,
            p.administrativeArea,
          ].where((s) => s != null && s.isNotEmpty).toList();
          if (parts.isNotEmpty) address = parts.join('، ');
        }
      } catch (_) {
        // نستمر بالإحداثيات الرقمية إذا فشل الـ geocoding
      }

      if (!mounted) return;
      setState(() {
        _selectedLocation = newLoc;
        _locationAddress = address;
      });
      _mapController.move(newLoc, 15.0);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('تعذّر تحديد الموقع: $e', style: GoogleFonts.cairo()),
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D1117),
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. نوع الخدمة
                      _buildSectionTitle('🔧 نوع الخدمة'),
                      const SizedBox(height: 12),
                      _buildServiceTypeSelector(),
                      const SizedBox(height: 24),

                      // 2. المورد
                      _buildSectionTitle('🏢 اختر المورد'),
                      const SizedBox(height: 12),
                      _buildSupplierDropdown(),
                      const SizedBox(height: 24),

                      // 3. الكميات (من الحاسبة)
                      if (widget.quantities != null) ...[
                        _buildSectionTitle('📊 الكميات المطلوبة'),
                        const SizedBox(height: 12),
                        _buildQuantitiesCard(),
                        const SizedBox(height: 24),
                      ],

                      // 4. الموقع
                      _buildSectionTitle('📍 موقع المشروع'),
                      const SizedBox(height: 12),
                      _buildLocationSection(),
                      const SizedBox(height: 24),

                      // 5. الملاحظات
                      _buildSectionTitle('📝 ملاحظات إضافية'),
                      const SizedBox(height: 12),
                      _buildNotesField(),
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
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_forward_ios_rounded,
                  color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 16),
          Text('طلب خدمة جديد',
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              )),
        ],
      ),
    );
  }

  // ── عنوان القسم ───────────────────────────────────────────
  Widget _buildSectionTitle(String title) {
    return Text(title,
        style: GoogleFonts.cairo(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ));
  }

  // ── اختيار نوع الخدمة ────────────────────────────────────
  Widget _buildServiceTypeSelector() {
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
                    : Colors.white.withOpacity(0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.accent
                      : Colors.white.withOpacity(0.1),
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
                        color: isSelected ? AppTheme.accent : Colors.white,
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 4),
                  Text(type.description,
                      style: GoogleFonts.cairo(
                        color: Colors.white.withOpacity(0.4),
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
  Widget _buildSupplierDropdown() {
    if (_loadingSuppliers) {
      return Container(
        height: 60,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(14),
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
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: Text('لا يوجد موردون نشطون حالياً',
            style: GoogleFonts.cairo(
                color: Colors.white.withOpacity(0.5), fontSize: 13)),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _selectedSupplier != null
              ? AppTheme.accent.withOpacity(0.5)
              : Colors.white.withOpacity(0.1),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<AppUser>(
          value: _selectedSupplier,
          hint: Text('اختر المورد...',
              style: GoogleFonts.cairo(
                  color: Colors.white.withOpacity(0.4), fontSize: 14)),
          isExpanded: true,
          dropdownColor: const Color(0xFF1A2332),
          icon: Icon(Icons.expand_more_rounded,
              color: Colors.white.withOpacity(0.5)),
          items: _suppliers.map((supplier) {
            return DropdownMenuItem(
              value: supplier,
              child: Text(supplier.fullName,
                  style: GoogleFonts.cairo(
                      color: Colors.white, fontSize: 14)),
            );
          }).toList(),
          onChanged: (v) => setState(() => _selectedSupplier = v),
        ),
      ),
    );
  }

  // ── عرض الكميات من الحاسبة ───────────────────────────────
  Widget _buildQuantitiesCard() {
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
                  label: 'خرسانة'),
              const SizedBox(width: 8),
              _QuantityChip(
                  icon: '🏭',
                  value: '${q.cementBags.ceil()} كيس',
                  label: 'أسمنت'),
              const SizedBox(width: 8),
              _QuantityChip(
                  icon: '🔩',
                  value: '${q.steelTons} طن',
                  label: 'حديد'),
            ],
          ),
        ],
      ),
    );
  }

  // ── قسم الموقع (خريطة + زر) ─────────────────────────────
  Widget _buildLocationSection() {
    return Column(
      children: [
        // عنوان الموقع المحدد
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(14)),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Row(
            children: [
              const Icon(Icons.location_on_rounded,
                  color: AppTheme.accent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(_locationAddress,
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: 13,
                    )),
              ),
              GestureDetector(
                onTap: _locating ? null : _getCurrentLocation,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppTheme.accent.withOpacity(0.5)),
                  ),
                  child: _locating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              color: AppTheme.accent, strokeWidth: 2))
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.my_location_rounded,
                                color: AppTheme.accent, size: 14),
                            const SizedBox(width: 4),
                            Text('موقعي',
                                style: GoogleFonts.cairo(
                                  color: AppTheme.accent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                )),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),

        // الخريطة
        ClipRRect(
          borderRadius:
              const BorderRadius.vertical(bottom: Radius.circular(14)),
          child: SizedBox(
            height: 220,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _selectedLocation,
                initialZoom: 13.0,
                onTap: (_, latLng) async {
                  // عند الضغط على الخريطة يتغير الموقع
                  String address =
                      '${latLng.latitude.toStringAsFixed(4)}, ${latLng.longitude.toStringAsFixed(4)}';
                  try {
                    final placemarks = await placemarkFromCoordinates(
                        latLng.latitude, latLng.longitude);
                    if (placemarks.isNotEmpty) {
                      final p = placemarks.first;
                      final parts = [
                        p.subLocality,
                        p.locality,
                        p.administrativeArea,
                      ]
                          .where(
                              (s) => s != null && s.isNotEmpty)
                          .toList();
                      if (parts.isNotEmpty) address = parts.join('، ');
                    }
                  } catch (_) {}
                  setState(() {
                    _selectedLocation = latLng;
                    _locationAddress = address;
                  });
                },
              ),
              children: [
                // طبقة بلاطات OpenStreetMap
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.tiez.app',
                ),
                // طبقة علامة الموقع
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _selectedLocation,
                      width: 48,
                      height: 48,
                      child: Column(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppTheme.accent,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      AppTheme.accent.withOpacity(0.5),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.location_on_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          // ذيل الدبوس
                          Container(
                            width: 3,
                            height: 12,
                            color: AppTheme.accent,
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
          child: Text('اضغط على الخريطة لتغيير الموقع',
              style: GoogleFonts.cairo(
                color: Colors.white.withOpacity(0.3),
                fontSize: 11,
              )),
        ),
      ],
    );
  }

  // ── حقل الملاحظات ─────────────────────────────────────────
  Widget _buildNotesField() {
    return TextField(
      controller: _notesCtrl,
      maxLines: 3,
      style: GoogleFonts.cairo(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: 'اكتب أي تفاصيل إضافية عن طلبك...',
        hintStyle: GoogleFonts.cairo(
            color: Colors.white.withOpacity(0.3), fontSize: 14),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        contentPadding: const EdgeInsets.all(16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              BorderSide(color: Colors.white.withOpacity(0.1)),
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
  const _QuantityChip(
      {required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(10),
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
                  color: Colors.white.withOpacity(0.4),
                  fontSize: 10,
                )),
          ],
        ),
      ),
    );
  }
}
