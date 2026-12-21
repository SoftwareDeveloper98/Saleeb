import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/utils/validators.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/saleeb_text_field.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/profile/domain/entities/student_profile.dart';
import 'package:saleeb_app/features/profile/presentation/cubit/profile_cubit.dart';

const _allTalents = [
  'موسيقى',
  'رسم',
  'رياضة',
  'تمثيل',
  'تصوير',
  'برمجة',
  'كتابة',
  'ترتيل',
];

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({required this.profile, super.key});

  final StudentProfile profile;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.fullName);
  late final _father = TextEditingController(
    text: widget.profile.confessionFather ?? '',
  );
  late DateTime? _birth = widget.profile.birthDate;
  late final Set<String> _talents = {...widget.profile.talents};

  @override
  void dispose() {
    _name.dispose();
    _father.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birth ?? DateTime(now.year - 13),
      firstDate: DateTime(now.year - 40),
      lastDate: now,
    );
    if (picked != null) setState(() => _birth = picked);
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<EditProfileCubit>().save(
      ProfileUpdate(
        fullName: _name.text,
        birthDate: _birth,
        confessionFather: _father.text,
        talents: _talents.toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<EditProfileCubit, EditProfileState>(
      listener: (context, state) {
        if (state.status.isSuccess) {
          context.read<AuthBloc>().add(const AuthUserRefreshed());
          showAppSnack(context, 'تم حفظ بياناتك');
          context.pop();
        } else if (state.status.isFailure) {
          showAppSnack(
            context,
            'مقدرناش نحفظ البيانات، تأكد منها وجرّب تاني.',
            error: true,
          );
        }
      },
      child: SaleebPage(
        title: 'تعديل البيانات',
        onBack: () => context.pop(),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              SaleebTextField(
                label: 'الاسم الكامل',
                icon: Icons.person_outline_rounded,
                controller: _name,
                validator: (v) => Validators.isValidFullName(v ?? '')
                    ? null
                    : 'اكتب اسمك الثنائي على الأقل',
              ),
              const SizedBox(height: 12),
              SelectField(
                label: 'تاريخ الميلاد',
                icon: Icons.cake_outlined,
                value: _birth?.arabicFullDate,
                onTap: _pickDate,
              ),
              const SizedBox(height: 12),
              SaleebTextField(
                label: 'اسم أب الاعتراف',
                icon: Icons.church_outlined,
                controller: _father,
              ),
              const SizedBox(height: 16),
              Text('المواهب والمهارات', style: AppText.h3),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in _allTalents)
                    FilterChip(
                      label: Text(
                        t,
                        style: AppText.chip.copyWith(
                          color: _talents.contains(t)
                              ? AppColors.white
                              : AppColors.textDark,
                        ),
                      ),
                      selected: _talents.contains(t),
                      selectedColor: AppColors.wine,
                      checkmarkColor: AppColors.white,
                      backgroundColor: AppColors.goldSoft,
                      onSelected: (on) => setState(
                        () => on ? _talents.add(t) : _talents.remove(t),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              BlocBuilder<EditProfileCubit, EditProfileState>(
                builder: (context, state) => PrimaryButton(
                  label: 'حفظ',
                  icon: Icons.check_rounded,
                  loading: state.status.isSubmitting,
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
