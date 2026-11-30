import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import 'design.dart';
import 'diary_store.dart';
import 'meal_analysis.dart';
import 'nutrition.dart';
import 'purchases.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({
    required this.store,
    required this.day,
    required this.mealType,
    required this.purchases,
    this.imagePicker,
    this.onUpgrade,
    super.key,
  });
  final DiaryStore store;
  final DateTime day;
  final MealType mealType;
  final PurchaseService purchases;
  final ImagePicker? imagePicker;
  final Future<void> Function()? onUpgrade;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  late final _picker = widget.imagePicker ?? ImagePicker();
  late MealType _type = widget.mealType;
  late DateTime _day = widget.day;
  Uint8List? _photo;
  String? _mime;
  List<Dish> _base = [];
  List<Dish> _dishes = [];
  bool _busy = false;
  bool _sample = false;
  int _sampleRevision = 0;
  bool _recovered = false;
  bool _recoveryStarted = false;
  String? _message;

  bool get _canRecover =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    widget.purchases.addListener(_updateAccess);
    _maybeRecover();
  }

  @override
  void dispose() {
    widget.purchases.removeListener(_updateAccess);
    super.dispose();
  }

  void _updateAccess() {
    setState(_maybeRecover);
  }

  void _maybeRecover() {
    if (_canRecover && widget.purchases.hasPro && !_recoveryStarted && !_busy) {
      _recoveryStarted = true;
      _busy = true;
      _recoverPhoto();
    }
  }

  Future<void> _recoverPhoto() async {
    try {
      final store = widget.store;
      final source = await store.readPhotoSource();
      if (source == null || !mounted || !widget.purchases.hasPro) return;
      final result = await _picker.retrieveLostData();
      try {
        await store.clearPhotoSource();
      } catch (_) {
        // The picker has already handed back any recovered photo.
      }
      if (!mounted || result.isEmpty) return;
      final photo = result.files?.firstOrNull;
      if (photo == null) {
        setState(
          () => _message =
              'The photo could not be recovered. Please choose it again.',
        );
        return;
      }
      await _reviewPhoto(
        photo,
        day: source.$1,
        type: source.$2,
        recovered: true,
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _message =
              'The photo could not be recovered. Please pick it again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick(ImageSource source) async {
    if (!widget.purchases.hasPro) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final store = widget.store;
      final day = widget.day;
      final type = widget.mealType;
      if (_canRecover) await store.recordPhotoSource(day, type);
      final XFile? file;
      try {
        if (!mounted || !widget.purchases.hasPro) return;
        file = await _picker.pickImage(
          source: source,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 86,
        );
      } finally {
        if (_canRecover) await store.clearPhotoSource();
      }
      if (file != null && mounted) {
        await _reviewPhoto(file, day: day, type: type);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = 'Could not open the photo. Check permissions or try a different photo.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reviewPhoto(
    XFile file, {
    required DateTime day,
    required MealType type,
    bool recovered = false,
  }) async {
    if (!widget.purchases.hasPro) return;
    final bytes = await file.readAsBytes();
    if (!mounted || !widget.purchases.hasPro) return;
    final mime = _imageType(bytes, file.mimeType);
    setState(() {
      _day = day;
      _type = type;
      _recovered = recovered;
      _photo = bytes;
      _mime = mime;
      _base = [];
      _dishes = [];
      _sample = false;
    });
    final analyzer = widget.store.analyzer;
    if (analyzer == null) {
      setState(
        () => _message =
            'Firebase AI isn’t connected. You can add dishes manually below.',
      );
      return;
    }
    if (mime == null || bytes.lengthInBytes >= 10 * 1024 * 1024) {
      setState(
        () => _message =
            'Try a JPEG, PNG, WebP or HEIC photo smaller than 10 MB.',
      );
      return;
    }
    try {
      final dishes = await analyzer
          .analyze(bytes, mime)
          .timeout(const Duration(seconds: 40));
      if (mounted) {
        setState(() {
          _base = dishes;
          _dishes = List.of(dishes);
        });
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _message = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = 'Photo analysis couldn’t finish. Try again or add dishes manually.',
        );
      }
    }
  }

  String? _imageType(Uint8List bytes, String? declared) {
    if (bytes.length < 12) return null;
    if (bytes[0] == 0xff && bytes[1] == 0xd8) return 'image/jpeg';
    if (bytes[0] == 0x89 &&
        String.fromCharCodes(bytes.sublist(1, 4)) == 'PNG') {
      return 'image/png';
    }
    if (String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return 'image/webp';
    }
    if (declared == 'image/heic' || declared == 'image/heif') return declared;
    return null;
  }

  void _showSample() => setState(() {
    _sampleRevision++;
    _day = widget.day;
    _type = widget.mealType;
    _recovered = false;
    _sample = true;
    _message = null;
    _photo = null;
    _mime = null;
    _base = List.of(sampleDishes);
    _dishes = List.of(sampleDishes);
  });

  Future<void> _editPortion(int index) async {
    final dish = _dishes[index];
    final grams = await showAppleSheet<int>(
      context,
      (context) => _PortionDialog(dish: dish),
    );
    if (mounted && grams != null) {
      setState(() => _dishes[index] = _base[index].withGrams(grams));
    }
  }

  Future<void> _addDish() async {
    final dish = await showAppleSheet<Dish>(
      context,
      (context) => const _DishDialog(),
    );
    if (mounted && dish != null) {
      setState(() {
        _base.add(dish);
        _dishes.add(dish);
      });
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final photo = _photo;
      await widget.store.addMeal(
        day: _day,
        type: _type,
        dishes: _dishes,
        photo: photo != null && photo.lengthInBytes < 10 * 1024 * 1024
            ? photo
            : null,
        mimeType: _mime,
      );
      if (mounted) Navigator.of(context).pop(_day);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = 'Could not save this meal. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totals = _dishes.fold(
      Nutrition.zero,
      (sum, dish) => sum + dish.nutrition,
    );
    final reviewing = _dishes.isNotEmpty;
    final hasPro = widget.purchases.hasPro;
    final preview = widget.purchases.isPreview;
    final c = context.apple;
    return _withTransition(
      Column(
        children: [
          Expanded(
            child: ApplePage(
              title: reviewing
                  ? 'On your plate.'
                  : hasPro || preview
                  ? 'Snap your meal.'
                  : 'Log your meal.',
              showBack: true,
              children: [
                Eyebrow(
                  _sample
                      ? 'SAMPLE ESTIMATE · NOT LIVE AI'
                      : reviewing
                      ? 'PORTIONS & NUTRITION'
                      : hasPro || preview
                      ? 'PHOTO FOOD LOG'
                      : 'FOOD LOG',
                ),
                const SizedBox(height: 8),
                Text(
                  _sample
                      ? 'Try editing portions with this example. No photo was analyzed.'
                      : reviewing
                      ? 'Check each portion before adding it to your diary.'
                      : hasPro
                      ? 'Use a clear photo that shows the whole plate, or add a dish manually.'
                      : 'Add a dish manually, or use CaloSnap Plus to scan a photo.',
                  style: TextStyle(color: c.secondary),
                ),
                const SizedBox(height: 18),
                if (_recovered)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Recovered photo · logs to ${DateFormat.yMMMd('en_US').format(_day)}.',
                      style: TextStyle(color: c.secondary),
                    ),
                  ),
                if (_photo != null)
                  ClipPath(
                    clipper: const ShapeBorderClipper(shape: AppleShape.card),
                    child: Image.memory(
                      _photo!,
                      height: 155,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) => const SizedBox(
                        height: 60,
                        child: Center(child: Text('Preview not available')),
                      ),
                    ),
                  ),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SurfaceCard(
                      color: c.tint(c.orange),
                      child: Text(_message!),
                    ),
                  ),
                if (_busy) const Center(child: CupertinoActivityIndicator()),
                if (!reviewing) ...[
                  if (hasPro)
                    SurfaceCard(
                      child: Column(
                        children: [
                          Icon(
                            CupertinoIcons.viewfinder,
                            size: 62,
                            color: c.action,
                          ),
                          const SizedBox(height: 14),
                          PrimaryButton(
                            'Take a photo',
                            icon: CupertinoIcons.camera,
                            onPressed: _busy
                                ? null
                                : () => _pick(ImageSource.camera),
                          ),
                          TextButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _pick(ImageSource.gallery),
                            icon: const Icon(CupertinoIcons.photo_on_rectangle),
                            label: const Text('Choose from gallery'),
                          ),
                        ],
                      ),
                    ),
                  if (!hasPro && !preview && widget.onUpgrade != null)
                    SurfaceCard(
                      child: PrimaryButton(
                        'View CaloSnap Plus',
                        icon: CupertinoIcons.sparkles,
                        onPressed: _busy ? null : widget.onUpgrade,
                      ),
                    ),
                  if (preview || (hasPro && widget.store.analyzer == null))
                    TextButton(
                      onPressed: _busy ? null : _showSample,
                      child: const Text('Try a sample estimate'),
                    ),
                ] else ...[
                  SurfaceCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: _stat('${totals.kcal}', 'kcal', c.orange),
                        ),
                        Expanded(
                          child: _stat(
                            '${totals.protein} g',
                            'Protein',
                            c.protein,
                          ),
                        ),
                        Expanded(
                          child: _stat('${totals.carbs} g', 'Carbs', c.blue),
                        ),
                        Expanded(
                          child: _stat('${totals.fat} g', 'Fat', c.yellow),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (var i = 0; i < _dishes.length; i++) ...[
                    SurfaceCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _dishes[i].name,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                Text(
                                  '${_dishes[i].grams} g · ${_dishes[i].nutrition.kcal} kcal',
                                  style: TextStyle(color: c.secondary),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: _busy ? null : () => _editPortion(i),
                            icon: const Icon(CupertinoIcons.pencil),
                            tooltip: 'Edit portion',
                          ),
                          IconButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                    _dishes.removeAt(i);
                                    _base.removeAt(i);
                                  }),
                            icon: const Icon(CupertinoIcons.xmark),
                            tooltip: 'Remove dish',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 7),
                  ],
                  const Eyebrow('MEAL'),
                  const SizedBox(height: AppleSpace.s),
                  IgnorePointer(
                    ignoring: _busy,
                    child: AppleSegments<MealType>(
                      labels: {
                        for (final type in MealType.values) type: type.label,
                      },
                      value: _type,
                      onChanged: (value) => setState(() => _type = value),
                    ),
                  ),
                ],
                TextButton.icon(
                  onPressed: _busy ? null : _addDish,
                  icon: const Icon(CupertinoIcons.add),
                  label: const Text('Add a dish manually'),
                ),
              ],
            ),
          ),
          if (reviewing)
            SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(
                AppleSpace.inset,
                0,
                AppleSpace.inset,
                AppleSpace.m,
              ),
              child: PrimaryButton(
                _sample ? 'Log sample meal' : 'Save to diary',
                icon: Icons.check,
                onPressed: _busy ? null : _save,
              ),
            ),
        ],
      ),
    );
  }

  Widget _withTransition(Widget child) => Scaffold(
    body: AppleContentTransition(
      stage: _sampleRevision,
      direction: _sampleRevision == 0 ? 0 : 1,
      child: child,
    ),
  );

  Widget _stat(String amount, String label, Color accent) => Column(
    children: [
      Icon(CupertinoIcons.circle_fill, size: 7, color: accent),
      const SizedBox(height: AppleSpace.xs),
      Text(amount, style: Theme.of(context).textTheme.titleMedium),
      Text(
        label,
        style: TextStyle(color: context.apple.secondary, fontSize: 12),
      ),
    ],
  );
}

class _PortionDialog extends StatefulWidget {
  const _PortionDialog({required this.dish});
  final Dish dish;

  @override
  State<_PortionDialog> createState() => _PortionDialogState();
}

class _PortionDialogState extends State<_PortionDialog> {
  late final _grams = TextEditingController(text: '${widget.dish.grams}');
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _grams.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppleFormSheet(
    title: widget.dish.name,
    content: Form(
      key: _form,
      child: _numberField(_grams, 'Portion (g)', min: 1, max: 2000),
    ),
    action: PrimaryButton(
      'Update',
      onPressed: () {
        if (_form.currentState!.validate()) {
          Navigator.pop(context, int.parse(_grams.text.trim()));
        }
      },
    ),
  );
}

class _DishDialog extends StatefulWidget {
  const _DishDialog();

  @override
  State<_DishDialog> createState() => _DishDialogState();
}

class _DishDialogState extends State<_DishDialog> {
  final _name = TextEditingController();
  final _grams = TextEditingController();
  final _kcal = TextEditingController();
  final _protein = TextEditingController(text: '0');
  final _carbs = TextEditingController(text: '0');
  final _fat = TextEditingController(text: '0');
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    for (final controller in [_name, _grams, _kcal, _protein, _carbs, _fat]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppleFormSheet(
    title: 'Add a dish',
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _name,
            maxLength: Dish.maxNameLength,
            decoration: const InputDecoration(
              labelText: 'Dish name',
              counterText: '',
            ),
            validator: (value) =>
                Dish.validName(value ?? '') ? null : 'Enter a valid dish name',
          ),
          for (final (controller, title, min, max) in [
            (_grams, 'Portion (g)', 1, 2000),
            (_kcal, 'Calories (kcal)', 0, 10000),
            (_protein, 'Protein (g)', 0, 2000),
            (_carbs, 'Carbs (g)', 0, 2000),
            (_fat, 'Fat (g)', 0, 2000),
          ])
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _numberField(controller, title, min: min, max: max),
            ),
        ],
      ),
    ),
    action: PrimaryButton(
      'Add dish',
      onPressed: () {
        if (!_form.currentState!.validate()) return;
        int number(TextEditingController c) => int.parse(c.text.trim());
        Navigator.pop(
          context,
          Dish(
            _name.text.trim(),
            number(_grams),
            Nutrition(
              number(_kcal),
              number(_protein),
              number(_carbs),
              number(_fat),
            ),
          ),
        );
      },
    ),
  );
}

TextFormField _numberField(
  TextEditingController controller,
  String label, {
  required int min,
  required int max,
}) => TextFormField(
  controller: controller,
  keyboardType: TextInputType.number,
  decoration: InputDecoration(labelText: label),
  validator: (value) {
    final n = int.tryParse(value?.trim() ?? '');
    return n == null || n < min || n > max ? 'Enter $min–$max' : null;
  },
);
