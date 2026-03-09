import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import 'driver_auth_screen.dart';
import '../../driver/presentation/driver_home_screen.dart';
import '../data/auth_providers.dart';
import '../domain/app_user.dart';
import '../domain/driver_signup_data.dart';
import 'widgets/otp_input.dart';

/// Steps: 0 = location, 1 = phone, 2 = OTP, 3 = personal info + photo, 4 = vehicle, 5 = route
const int _driverTotalSteps = 6;

/// Preset routes (same as parent bus routes for consistency)
const List<({String id, String label})> _driverRoutes = [
  (id: 'bus_1', label: 'Route A — Main Street'),
  (id: 'bus_2', label: 'Route B — Oak Avenue'),
  (id: 'bus_3', label: 'Route C — Park Lane'),
  (id: 'bus_4', label: 'Route D — School Express'),
];

class DriverSignupFlowScreen extends ConsumerStatefulWidget {
  const DriverSignupFlowScreen({super.key});

  static const routeName = 'driverSignupFlow';

  @override
  ConsumerState<DriverSignupFlowScreen> createState() =>
      _DriverSignupFlowScreenState();
}

class _DriverSignupFlowScreenState extends ConsumerState<DriverSignupFlowScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  DriverSignupData _data = const DriverSignupData();
  bool _isSubmitting = false;
  String? _submitError;

  bool get _canGoNext {
    switch (_currentStep) {
      case 0:
        return _locationGranted;
      case 1:
        return _data.phone != null && _data.phone!.trim().length >= 10;
      case 2:
        return _data.otp != null && _data.otp!.length == 6;
      case 3:
        return _data.name != null &&
            _data.name!.trim().isNotEmpty &&
            _data.email != null &&
            _data.email!.trim().isNotEmpty &&
            _data.photoPath != null &&
            _data.photoPath!.isNotEmpty &&
            _data.yearsOfExperience != null &&
            _data.yearsOfExperience! >= 0;
      case 4:
        return _data.vehicleModel != null &&
            _data.vehicleModel!.trim().isNotEmpty &&
            _data.vehicleColor != null &&
            _data.vehicleColor!.trim().isNotEmpty &&
            _data.licensePlate != null &&
            _data.licensePlate!.trim().isNotEmpty;
      case 5:
        return _data.selectedRouteId != null &&
            _data.selectedRouteId!.trim().isNotEmpty;
      default:
        return false;
    }
  }

  bool _locationGranted = false;
  LocationPermission? _locationPermissionStatus;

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
    if (_currentStep < _driverTotalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep++);
    } else {
      _submit();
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
      });
    } else {
      context.goNamed(DriverAuthScreen.routeName);
    }
  }

  Future<void> _submit() async {
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });
    final repo = ref.read(driverAuthRepositoryProvider);
    try {
      final email = '${_data.phone}@driver.tracker';
      await repo.signUp(
        name: _data.name ?? '',
        email: email,
        password: 'otp_verified',
        role: UserRole.driver,
      );
      if (!mounted) return;
      context.goNamed(DriverHomeScreen.routeName);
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
    const stepTitles = [
      'Location',
      'Phone number',
      'Verify OTP',
      'Your information',
      'Vehicle details',
      'Route',
    ];

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Driver registration'),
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
                _driverTotalSteps,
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
                  _DriverLocationStep(
                    granted: _locationGranted,
                    permissionStatus: _locationPermissionStatus,
                    onRequestPermission: _requestLocationPermission,
                    onRetry: _checkLocationPermission,
                  ),
                  _DriverPhoneStep(
                    phone: _data.phone,
                    onChanged: (p) =>
                        setState(() => _data = _data.copyWith(phone: p)),
                  ),
                  _DriverOtpStep(
                    phone: _data.phone,
                    otp: _data.otp,
                    onChanged: (o) => setState(() => _data = _data.copyWith(otp: o)),
                  ),
                  _DriverPersonalInfoStep(
                    data: _data,
                    onChanged: (d) => setState(() => _data = d),
                  ),
                  _DriverVehicleStep(
                    data: _data,
                    onChanged: (d) => setState(() => _data = d),
                  ),
                  _DriverRouteStep(
                    selectedRouteId: _data.selectedRouteId,
                    onChanged: (id) => setState(
                        () => _data = _data.copyWith(selectedRouteId: id)),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: (_canGoNext && !_isSubmitting) ? _next : null,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          _currentStep == _driverTotalSteps - 1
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

// --- Step 0: Location (driver: needed for live tracking) ---

class _DriverLocationStep extends StatelessWidget {
  const _DriverLocationStep({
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
                  'Drivers need location on so we can share your live position with parents. Please allow location access when prompted.',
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
                icon: const Icon(Icons.location_on_outlined),
                label: const Text('Allow location access'),
              ),
          ],
        ],
      ),
    );
  }
}

// --- Step 1: Phone ---

class _DriverPhoneStep extends StatefulWidget {
  const _DriverPhoneStep({required this.phone, required this.onChanged});

  final String? phone;
  final ValueChanged<String?> onChanged;

  @override
  State<_DriverPhoneStep> createState() => _DriverPhoneStepState();
}

class _DriverPhoneStepState extends State<_DriverPhoneStep> {
  final _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _phoneController.text = widget.phone ?? '';
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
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
            'Enter your mobile number. We’ll send a code on the next screen.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _phoneController,
            decoration: const InputDecoration(
              labelText: 'Mobile number',
              hintText: '10 digits',
            ),
            keyboardType: TextInputType.phone,
            onChanged: (v) =>
                widget.onChanged(v.trim().isEmpty ? null : v.trim()),
          ),
        ],
      ),
    );
  }
}

// --- Step 2: OTP (6 single-digit boxes) ---

class _DriverOtpStep extends StatelessWidget {
  const _DriverOtpStep({
    required this.phone,
    required this.otp,
    required this.onChanged,
  });

  final String? phone;
  final String? otp;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'We’ve sent a 6-digit code to $phone. Enter it below.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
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

// --- Step 3: Personal info (name, email, photo: gallery or camera) ---

class _DriverPersonalInfoStep extends StatefulWidget {
  const _DriverPersonalInfoStep({
    required this.data,
    required this.onChanged,
  });

  final DriverSignupData data;
  final ValueChanged<DriverSignupData> onChanged;

  @override
  State<_DriverPersonalInfoStep> createState() =>
      _DriverPersonalInfoStepState();
}

class _DriverPersonalInfoStepState extends State<_DriverPersonalInfoStep> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _yearsController = TextEditingController();
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.data.name ?? '';
    _emailController.text = widget.data.email ?? '';
    _yearsController.text = widget.data.yearsOfExperience != null
        ? widget.data.yearsOfExperience.toString()
        : '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _yearsController.dispose();
    super.dispose();
  }

  Future<void> _showPhotoSourceBottomSheet() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Select from gallery'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Capture from camera'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    try {
      final file = await _picker.pickImage(source: source);
      if (file != null && mounted) {
        widget.onChanged(widget.data.copyWith(photoPath: file.path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick image: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasPhoto = widget.data.photoPath != null &&
        widget.data.photoPath!.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Your name, email, and a photo help parents recognize you.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Full name',
              hintText: 'e.g. John Smith',
            ),
            onChanged: (v) =>
                widget.onChanged(widget.data.copyWith(name: v.trim())),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'e.g. john@example.com',
            ),
            keyboardType: TextInputType.emailAddress,
            onChanged: (v) =>
                widget.onChanged(widget.data.copyWith(email: v.trim())),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _yearsController,
            decoration: const InputDecoration(
              labelText: 'Years of experience',
              hintText: 'e.g. 5',
            ),
            keyboardType: TextInputType.number,
            onChanged: (v) {
              final parsed = int.tryParse(v.trim());
              widget.onChanged(widget.data.copyWith(
                  yearsOfExperience: parsed != null && parsed >= 0 ? parsed : null));
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Photo',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
            InkWell(
            onTap: _showPhotoSourceBottomSheet,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              height: 160,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow.withOpacity(0.5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: theme.colorScheme.outline.withOpacity(0.6),
                ),
              ),
              child: hasPhoto
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.file(
                        File(widget.data.photoPath!),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      ),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_a_photo,
                          size: 48,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tap to upload',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Gallery or camera',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- Step 3: Vehicle details ---

class _DriverVehicleStep extends StatefulWidget {
  const _DriverVehicleStep({
    required this.data,
    required this.onChanged,
  });

  final DriverSignupData data;
  final ValueChanged<DriverSignupData> onChanged;

  @override
  State<_DriverVehicleStep> createState() => _DriverVehicleStepState();
}

class _DriverVehicleStepState extends State<_DriverVehicleStep> {
  late TextEditingController _modelController;
  late TextEditingController _colorController;
  late TextEditingController _plateController;

  @override
  void initState() {
    super.initState();
    _modelController = TextEditingController(text: widget.data.vehicleModel ?? '');
    _colorController = TextEditingController(text: widget.data.vehicleColor ?? '');
    _plateController = TextEditingController(text: widget.data.licensePlate ?? '');
  }

  @override
  void dispose() {
    _modelController.dispose();
    _colorController.dispose();
    _plateController.dispose();
    super.dispose();
  }

  void _sync() {
    widget.onChanged(widget.data.copyWith(
      vehicleModel: _modelController.text.trim(),
      vehicleColor: _colorController.text.trim(),
      licensePlate: _plateController.text.trim(),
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
            'Enter the details of the vehicle you’ll be driving.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _modelController,
            decoration: const InputDecoration(
              labelText: 'Vehicle model',
              hintText: 'e.g. Blue Bird Vision',
            ),
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => _sync(),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _colorController,
            decoration: const InputDecoration(
              labelText: 'Vehicle color',
              hintText: 'e.g. Yellow',
            ),
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => _sync(),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _plateController,
            decoration: const InputDecoration(
              labelText: 'License plate',
              hintText: 'e.g. ABC 1234',
            ),
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => _sync(),
          ),
        ],
      ),
    );
  }
}

// --- Step 4: Route selection ---

class _DriverRouteStep extends StatelessWidget {
  const _DriverRouteStep({
    required this.selectedRouteId,
    required this.onChanged,
  });

  final String? selectedRouteId;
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
            'Select the route your bus will run.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            value: selectedRouteId,
            decoration: const InputDecoration(
              labelText: 'Bus route',
            ),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text('Select a route…'),
              ),
              ..._driverRoutes.map(
                (r) => DropdownMenuItem(
                  value: r.id,
                  child: Text(r.label),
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
