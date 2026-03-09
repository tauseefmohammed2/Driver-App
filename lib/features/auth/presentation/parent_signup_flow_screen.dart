import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

import 'parent_auth_screen.dart';
import '../../parent/presentation/parent_home_screen.dart';
import '../data/auth_providers.dart';
import '../data/child_lookup_repository.dart';
import '../domain/app_user.dart';
import '../domain/parent_signup_data.dart';
import 'widgets/otp_input.dart';

/// Total steps: 0 = location, 1 = parent info (father then mother), 2 = OTP father, 3 = OTP mother, 4 = child, 5 = address, 6 = bus, 7 = notifications
const int _totalSteps = 8;

class ParentSignupFlowScreen extends ConsumerStatefulWidget {
  const ParentSignupFlowScreen({super.key});

  static const routeName = 'parentSignupFlow';

  @override
  ConsumerState<ParentSignupFlowScreen> createState() =>
      _ParentSignupFlowScreenState();
}

class _ParentSignupFlowScreenState extends ConsumerState<ParentSignupFlowScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  ParentSignupData _data = const ParentSignupData();
  bool _isSubmitting = false;
  String? _submitError;

  bool get _canGoNext {
    switch (_currentStep) {
      case 0:
        return _locationGranted;
      case 1:
        return _data.motherName != null &&
            _data.motherName!.trim().isNotEmpty &&
            _data.motherPhone != null &&
            _data.motherPhone!.trim().isNotEmpty &&
            (_data.motherEmail != null && _data.motherEmail!.trim().isNotEmpty) &&
            _data.fatherName != null &&
            _data.fatherName!.trim().isNotEmpty &&
            _data.fatherPhone != null &&
            _data.fatherPhone!.trim().isNotEmpty &&
            (_data.fatherEmail != null && _data.fatherEmail!.trim().isNotEmpty);
      case 2:
        return _data.fatherOtp != null && _data.fatherOtp!.length == 6;
      case 3:
        return _data.motherOtp != null && _data.motherOtp!.length == 6;
      case 4:
        return _data.children.isNotEmpty &&
            _data.children.every((c) =>
                c.name.trim().isNotEmpty &&
                c.grade.trim().isNotEmpty &&
                c.studentId.trim().isNotEmpty);
      case 5:
        return _data.pickupLat != null && _data.pickupLng != null;
      case 6:
        return _data.selectedBusId != null &&
            _data.selectedBusId!.trim().isNotEmpty;
      case 7:
        return true;
      default:
        return false;
    }
  }

  bool _locationGranted = false;
  LocationPermission? _locationPermissionStatus;
  bool _isLoadingChildren = false;
  String? _childrenLoadError;

  @override
  void initState() {
    super.initState();
    _checkLocationPermission();
  }

  Future<void> _checkLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled && mounted) {
      setState(() => _locationPermissionStatus = LocationPermission.denied);
      return;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (!mounted) return;
    setState(() {
      _locationPermissionStatus = permission;
      _locationGranted = permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    });
  }

  Future<void> _requestLocationPermission() async {
    final status = await Permission.locationWhenInUse.request();
    if (!mounted) return;
    if (status.isGranted) {
      setState(() {
        _locationGranted = true;
        _locationPermissionStatus = LocationPermission.whileInUse;
      });
    } else {
      await _checkLocationPermission();
    }
  }

  void _next() {
    if (_currentStep < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep++);
    } else {
      _submit();
    }
  }

  /// After father OTP: fetch children from school DB, then go to child verify step.
  Future<void> _fetchChildrenThenNext() async {
    final fatherPhone = _data.fatherPhone?.trim();
    if (fatherPhone == null || fatherPhone.isEmpty) return;

    setState(() {
      _isLoadingChildren = true;
      _childrenLoadError = null;
    });

    final repo = ref.read(childLookupRepositoryProvider);
    try {
      final children = await repo.getChildrenByParentPhone(fatherPhone);
      if (!mounted) return;
      setState(() {
        _data = _data.copyWith(children: children);
        _isLoadingChildren = false;
        _childrenLoadError = null;
      });
      _next();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingChildren = false;
        _childrenLoadError =
            'Could not load child details. Please check your connection and try again.';
      });
    }
  }

  void _back() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() {
        _currentStep--;
        _submitError = null;
        _childrenLoadError = null;
      });
    } else {
      context.goNamed(ParentAuthScreen.routeName);
    }
  }

  Future<void> _submit() async {
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });
    final repo = ref.read(authRepositoryProvider);
    try {
      // Register with primary (mother) phone as identifier for mock
      final email = '${_data.motherPhone}@parent.tracker';
      final name = '${_data.motherName ?? ''} & ${_data.fatherName ?? ''}';
      await repo.signUp(
        name: name.trim(),
        email: email,
        password: 'otp_verified',
        role: UserRole.parent,
      );
      if (!mounted) return;
      context.goNamed(ParentHomeScreen.routeName);
    } on StateError catch (e) {
      if (!mounted) return;
      setState(() {
        _submitError = e.message;
        _isSubmitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitError = 'Something went wrong. Please try again.';
        _isSubmitting = false;
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stepTitles = const [
      'Location',
      'Your information',
      'Verify OTP (Father)',
      'Verify OTP (Mother)',
      'Child details',
      'Pickup address',
      'Bus selection',
      'Notifications',
    ];

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Parent registration'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _back,
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(36),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            child: Row(
              children: List.generate(
                _totalSteps,
                (i) => Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    height: 5,
                    decoration: BoxDecoration(
                      color: i <= _currentStep
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Text(
                stepTitles[_currentStep],
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _LocationPermissionStep(
                    granted: _locationGranted,
                    permissionStatus: _locationPermissionStatus,
                    onRequestPermission: _requestLocationPermission,
                    onRetry: _checkLocationPermission,
                  ),
                  _ParentInfoStep(
                    data: _data,
                    onChanged: (d) => setState(() => _data = d),
                  ),
                  _ParentFatherOtpStep(
                    phone: _data.fatherPhone,
                    otp: _data.fatherOtp,
                    onChanged: (o) => setState(() => _data = _data.copyWith(fatherOtp: o)),
                  ),
                  _ParentMotherOtpStep(
                    phone: _data.motherPhone,
                    otp: _data.motherOtp,
                    onChanged: (o) => setState(() => _data = _data.copyWith(motherOtp: o)),
                  ),
                  _ChildDetailsVerifyStep(children: _data.children),
                  _AddressStep(
                    data: _data,
                    onChanged: (d) => setState(() => _data = d),
                  ),
                  _BusSelectionStep(
                    selectedBusId: _data.selectedBusId,
                    onChanged: (id) =>
                        setState(() => _data = _data.copyWith(selectedBusId: id)),
                  ),
                  _NotificationPreferencesStep(
                    minutesBefore: _data.notifyMinutesBefore,
                    onChanged: (m) => setState(
                        () => _data = _data.copyWith(notifyMinutesBefore: m)),
                  ),
                ],
              ),
            ),
            if (_submitError != null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _submitError!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (_childrenLoadError != null && _currentStep == 2) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _childrenLoadError!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: (_canGoNext && !_isSubmitting && !_isLoadingChildren)
                      ? (_currentStep == 2 ? _fetchChildrenThenNext : _next)
                      : null,
                  child: _isSubmitting || _isLoadingChildren
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          _currentStep == _totalSteps - 1
                              ? 'Complete registration'
                              : 'Continue',
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Step 0: Location permission ---

class _LocationPermissionStep extends StatelessWidget {
  const _LocationPermissionStep({
    required this.granted,
    required this.permissionStatus,
    required this.onRequestPermission,
    required this.onRetry,
  });

  final bool granted;
  final LocationPermission? permissionStatus;
  final VoidCallback onRequestPermission;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                Icon(
                  granted ? Icons.location_on_rounded : Icons.location_off_rounded,
                  size: 64,
                  color: granted
                      ? Colors.green.shade600
                      : theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  granted
                      ? 'Location access granted'
                      : 'Location access needed',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'We need your location to set your pickup point and to show you when the bus is near. Please allow location access when prompted by your device.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          if (granted) ...[
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.green.shade600, size: 28),
                const SizedBox(width: 8),
                Text(
                  'Location has been provided',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 24),
            if (permissionStatus == LocationPermission.denied ||
                permissionStatus == LocationPermission.deniedForever) ...[
              Text(
                'Location was denied. Enable it in Settings to continue, or tap below to request again.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Request location access'),
              ),
            ] else
              FilledButton.icon(
                onPressed: onRequestPermission,
                icon: const Icon(Icons.location_on_rounded),
                label: const Text('Allow location access'),
              ),
          ],
        ],
      ),
    );
  }
}

// --- Step 1: Parent info (both parents: name, phone, email) ---

class _ParentInfoStep extends StatefulWidget {
  const _ParentInfoStep({required this.data, required this.onChanged});

  final ParentSignupData data;
  final ValueChanged<ParentSignupData> onChanged;

  @override
  State<_ParentInfoStep> createState() => _ParentInfoStepState();
}

class _ParentInfoStepState extends State<_ParentInfoStep> {
  late TextEditingController _motherName;
  late TextEditingController _motherPhone;
  late TextEditingController _motherEmail;
  late TextEditingController _fatherName;
  late TextEditingController _fatherPhone;
  late TextEditingController _fatherEmail;

  @override
  void initState() {
    super.initState();
    _motherName = TextEditingController(text: widget.data.motherName ?? '');
    _motherPhone = TextEditingController(text: widget.data.motherPhone ?? '');
    _motherEmail = TextEditingController(text: widget.data.motherEmail ?? '');
    _fatherName = TextEditingController(text: widget.data.fatherName ?? '');
    _fatherPhone = TextEditingController(text: widget.data.fatherPhone ?? '');
    _fatherEmail = TextEditingController(text: widget.data.fatherEmail ?? '');
  }

  @override
  void dispose() {
    _motherName.dispose();
    _motherPhone.dispose();
    _motherEmail.dispose();
    _fatherName.dispose();
    _fatherPhone.dispose();
    _fatherEmail.dispose();
    super.dispose();
  }

  void _syncToData() {
    widget.onChanged(widget.data.copyWith(
      motherName: _motherName.text.trim(),
      motherPhone: _motherPhone.text.trim(),
      motherEmail: _motherEmail.text.trim(),
      fatherName: _fatherName.text.trim(),
      fatherPhone: _fatherPhone.text.trim(),
      fatherEmail: _fatherEmail.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Register both parents. You’ll sign in with your phone number and OTP. We’ll send codes in the next step.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          _SectionLabel(label: 'Father'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _fatherName,
            decoration: const InputDecoration(
              labelText: 'Full name',
              hintText: 'e.g. John Doe',
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => _syncToData(),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _fatherPhone,
            decoration: const InputDecoration(
              labelText: 'Mobile number',
              hintText: '10 digits',
            ),
            keyboardType: TextInputType.phone,
            onChanged: (_) => _syncToData(),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _fatherEmail,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'e.g. john@example.com',
            ),
            keyboardType: TextInputType.emailAddress,
            onChanged: (_) => _syncToData(),
          ),
          const SizedBox(height: 24),
          _SectionLabel(label: 'Mother'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _motherName,
            decoration: const InputDecoration(
              labelText: 'Full name',
              hintText: 'e.g. Jane Doe',
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => _syncToData(),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _motherPhone,
            decoration: const InputDecoration(
              labelText: 'Mobile number',
              hintText: '10 digits',
            ),
            keyboardType: TextInputType.phone,
            onChanged: (_) => _syncToData(),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _motherEmail,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'e.g. jane@example.com',
            ),
            keyboardType: TextInputType.emailAddress,
            onChanged: (_) => _syncToData(),
          ),
        ],
      ),
    );
  }
}

// --- Step 2: OTP verification for Mother (separate screen) ---

class _ParentMotherOtpStep extends StatelessWidget {
  const _ParentMotherOtpStep({
    required this.phone,
    required this.otp,
    required this.onChanged,
  });

  final String? phone;
  final String? otp;
  final ValueChanged<String> onChanged;

  String get _last4 => (phone != null && phone!.length >= 4)
      ? phone!.substring(phone!.length - 4)
      : '••••';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'We’ve sent a 6-digit code to Mother’s number.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '••••$_last4',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 28),
          OtpInput(
            length: 6,
            autofocus: true,
            onChanged: onChanged,
            onComplete: onChanged,
          ),
        ],
      ),
    );
  }
}

// --- Step 3: OTP verification for Father (separate screen) ---

class _ParentFatherOtpStep extends StatelessWidget {
  const _ParentFatherOtpStep({
    required this.phone,
    required this.otp,
    required this.onChanged,
  });

  final String? phone;
  final String? otp;
  final ValueChanged<String> onChanged;

  String get _last4 => (phone != null && phone!.length >= 4)
      ? phone!.substring(phone!.length - 4)
      : '••••';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'We’ve sent a 6-digit code to Father’s number.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '••••$_last4',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 28),
          OtpInput(
            length: 6,
            autofocus: true,
            onChanged: onChanged,
            onComplete: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      label,
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

// --- Step 4: Child details (read-only, from school DB — verify and continue) ---

class _ChildDetailsVerifyStep extends StatelessWidget {
  const _ChildDetailsVerifyStep({required this.children});

  final List<ChildInfo> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'We’ve pulled the following child details from the school records. Please verify they are correct and continue. Details cannot be changed here.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          ...List.generate(children.length, (i) {
            return _ChildVerifyCard(
              index: i + 1,
              child: children[i],
            );
          }),
        ],
      ),
    );
  }
}

class _ChildVerifyCard extends StatelessWidget {
  const _ChildVerifyCard({
    required this.index,
    required this.child,
  });

  final int index;
  final ChildInfo child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Child $index',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            _ReadOnlyRow(label: 'Name', value: child.name),
            const SizedBox(height: 8),
            _ReadOnlyRow(label: 'Grade', value: child.grade),
            const SizedBox(height: 8),
            _ReadOnlyRow(label: 'Student ID', value: child.studentId),
          ],
        ),
      ),
    );
  }
}

class _ReadOnlyRow extends StatelessWidget {
  const _ReadOnlyRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? '—' : value,
            style: theme.textTheme.bodyLarge,
          ),
        ),
      ],
    );
  }
}

// --- Step 5: Address (map with current location + tap to drop pin) ---

class _AddressStep extends StatefulWidget {
  const _AddressStep({required this.data, required this.onChanged});

  final ParentSignupData data;
  final ValueChanged<ParentSignupData> onChanged;

  @override
  State<_AddressStep> createState() => _AddressStepState();
}

class _AddressStepState extends State<_AddressStep> {
  bool _loading = false;
  String? _error;
  double? _lat;
  double? _lng;
  GoogleMapController? _mapController;
  static const _defaultLat = 37.4220;
  static const _defaultLng = -122.0841;

  @override
  void initState() {
    super.initState();
    _lat = widget.data.pickupLat;
    _lng = widget.data.pickupLng;
    if (_lat == null || _lng == null) _loadCurrentLocation();
  }

  Future<void> _loadCurrentLocation() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      );
      if (!mounted) return;
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _loading = false;
      });
      widget.onChanged(widget.data.copyWith(
        pickupLat: pos.latitude,
        pickupLng: pos.longitude,
        pickupAddressLabel: 'Current location',
      ));
      _mapController?.animateCamera(
        CameraUpdate.newLatLng(LatLng(pos.latitude, pos.longitude)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not get location. Check permissions.';
        _loading = false;
        if (_lat == null) _lat = _defaultLat;
        if (_lng == null) _lng = _defaultLng;
      });
    }
  }

  void _onMapTap(LatLng position) {
    setState(() {
      _lat = position.latitude;
      _lng = position.longitude;
    });
    widget.onChanged(widget.data.copyWith(
      pickupLat: position.latitude,
      pickupLng: position.longitude,
      pickupAddressLabel: 'Dropped pin',
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lat = _lat ?? _defaultLat;
    final lng = _lng ?? _defaultLng;
    final hasPickup = widget.data.pickupLat != null && widget.data.pickupLng != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Set your pickup point. Your current location is shown on the map. Tap "Use current location" or tap anywhere on the map to drop a pin.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: theme.colorScheme.error, fontSize: 13),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 280,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: LatLng(lat, lng),
                      zoom: 15,
                    ),
                    onMapCreated: (controller) {
                      _mapController = controller;
                    },
                    onTap: _onMapTap,
                    myLocationEnabled: true,
                    myLocationButtonEnabled: false,
                    markers: hasPickup
                        ? {
                            Marker(
                              markerId: const MarkerId('pickup'),
                              position: LatLng(
                                widget.data.pickupLat!,
                                widget.data.pickupLng!,
                              ),
                              draggable: true,
                              onDragEnd: (LatLng position) {
                                setState(() {
                                  _lat = position.latitude;
                                  _lng = position.longitude;
                                });
                                widget.onChanged(widget.data.copyWith(
                                  pickupLat: position.latitude,
                                  pickupLng: position.longitude,
                                  pickupAddressLabel: 'Dropped pin',
                                ));
                              },
                            ),
                          }
                        : {},
                  ),
                  if (_loading)
                    Positioned.fill(
                      child: Container(
                        color: theme.colorScheme.surface.withOpacity(0.7),
                        child: const Center(
                          child: CircularProgressIndicator(),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Material(
                      elevation: 2,
                      borderRadius: BorderRadius.circular(8),
                      child: IconButton(
                        onPressed: _loading ? null : _loadCurrentLocation,
                        icon: const Icon(Icons.my_location),
                        tooltip: 'Use current location',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _loading ? null : _loadCurrentLocation,
            icon: const Icon(Icons.my_location, size: 20),
            label: const Text('Use current location as pickup point'),
          ),
          if (hasPickup) ...[
            const SizedBox(height: 12),
            Text(
              'Pickup: ${widget.data.pickupAddressLabel ?? "Set"} • ${widget.data.pickupLat!.toStringAsFixed(5)}, ${widget.data.pickupLng!.toStringAsFixed(5)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// --- Step 4: Bus selection ---

const _presetBuses = [
  ('bus_1', 'Route A — Main Street'),
  ('bus_2', 'Route B — Oak Avenue'),
  ('bus_3', 'Route C — Park Lane'),
  ('bus_4', 'Route D — School Express'),
];

class _BusSelectionStep extends StatelessWidget {
  const _BusSelectionStep({
    required this.selectedBusId,
    required this.onChanged,
  });

  final String? selectedBusId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Select the bus route assigned to your child or children.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(
            value: selectedBusId,
            decoration: const InputDecoration(
              labelText: 'Bus route',
            ),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text('Select a bus…'),
              ),
              ..._presetBuses.map(
                (e) => DropdownMenuItem(
                  value: e.$1,
                  child: Text(e.$2),
                ),
              ),
            ],
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

// --- Step 5: Notification preferences ---

class _NotificationPreferencesStep extends StatelessWidget {
  const _NotificationPreferencesStep({
    required this.minutesBefore,
    required this.onChanged,
  });

  final int minutesBefore;
  final ValueChanged<int> onChanged;

  static const _options = [15, 10, 5];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'How many minutes before the driver arrives or before your child is dropped off would you like to be notified?',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          ..._options.map((minutes) {
            final selected = minutesBefore == minutes;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: RadioListTile<int>(
                value: minutes,
                groupValue: minutesBefore,
                onChanged: (v) => v != null ? onChanged(v) : null,
                title: Text('$minutes minutes before'),
                subtitle: Text(
                  minutes == 15
                      ? 'Earliest alert'
                      : minutes == 5
                          ? 'Last-minute alert'
                          : 'Balanced',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: selected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant,
                    width: selected ? 2 : 1,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
