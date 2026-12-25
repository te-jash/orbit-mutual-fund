import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/constants/app_colors.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/di/injection_container.dart';
import 'package:orbit_mutual_fund/core/routing/route_names.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';
import 'package:orbit_mutual_fund/core/widgets/common_widgets.dart';
import 'package:orbit_mutual_fund/features/authentication/presentation/bloc/login_cubit.dart';

/// Authentication screen (`SCR-01`) handling demo login, inline validation,
/// password visibility toggling, keyboard navigation, and stack replacement.
class LoginPage extends StatelessWidget {
  /// Creates a [LoginPage].
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LoginCubit>(
      create: (_) => sl<LoginCubit>(),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _usernameFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _onSubmit() {
    FocusScope.of(context).unfocus();
    context.read<LoginCubit>().submit(
          rawUsername: _usernameController.text,
          rawPassword: _passwordController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return BlocListener<LoginCubit, LoginState>(
      listener: (context, state) {
        if (state.shouldClearPassword) {
          _passwordController.clear();
        }
        if (state.isSuccess) {
          // LGN-07: Replace navigation stack with Home tab.
          context.go(RouteNames.home);
        }
      },
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Brand header
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: <Color>[
                              AppColors.primaryNavy,
                              AppColors.secondaryBlue,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(
                          Icons.trending_up_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      AppStrings.appName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: colors.primaryAccent,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.appTagline,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),

                    // Form card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: BlocBuilder<LoginCubit, LoginState>(
                          builder: (context, state) {
                            final cubit = context.read<LoginCubit>();
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Text(
                                  AppStrings.loginTitle,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: colors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  AppStrings.loginSubtitle,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),

                                if (state.authError != null) ...<Widget>[
                                  Semantics(
                                    liveRegion: true,
                                    child: Container(
                                      padding:
                                          const EdgeInsets.all(AppSpacing.md),
                                      decoration: BoxDecoration(
                                        color: colors.negativeSoft,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: colors.negative
                                              .withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: Row(
                                        children: <Widget>[
                                          Icon(
                                            Icons.error_outline_rounded,
                                            size: 18,
                                            color: colors.negative,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              state.authError!,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                                color: colors.negative,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                ],

                                CustomTextField(
                                  controller: _usernameController,
                                  focusNode: _usernameFocus,
                                  label: AppStrings.usernameLabel,
                                  hint: AppStrings.usernameHint,
                                  enabled: !state.isSubmitting,
                                  errorText: state.usernameError,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  keyboardType: TextInputType.text,
                                  textInputAction: TextInputAction.next,
                                  prefixIcon: const Icon(
                                    Icons.person_outline_rounded,
                                    size: 20,
                                  ),
                                  onChanged: (_) => cubit.clearUsernameError(),
                                  onSubmitted: (_) {
                                    // LGN-08: Next moves focus to password.
                                    _passwordFocus.requestFocus();
                                  },
                                ),
                                const SizedBox(height: AppSpacing.md),

                                CustomTextField(
                                  controller: _passwordController,
                                  focusNode: _passwordFocus,
                                  label: AppStrings.passwordLabel,
                                  hint: AppStrings.passwordHint,
                                  enabled: !state.isSubmitting,
                                  errorText: state.passwordError,
                                  // LGN-03: Obscured by default, no autocorrect/suggestions.
                                  obscureText: state.obscurePassword,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  keyboardType: TextInputType.visiblePassword,
                                  textInputAction: TextInputAction.done,
                                  prefixIcon: const Icon(
                                    Icons.lock_outline_rounded,
                                    size: 20,
                                  ),
                                  suffixIcon: IconButton(
                                    tooltip: state.obscurePassword
                                        ? 'Show password'
                                        : 'Hide password',
                                    icon: Icon(
                                      state.obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      size: 20,
                                    ),
                                    onPressed: state.isSubmitting
                                        ? null
                                        : cubit.togglePasswordVisibility,
                                  ),
                                  onChanged: (_) => cubit.clearPasswordError(),
                                  // LGN-08: Done submits the form.
                                  onSubmitted: (_) => _onSubmit(),
                                ),
                                const SizedBox(height: AppSpacing.xl),

                                PrimaryButton(
                                  label: AppStrings.loginButton,
                                  isLoading: state.isSubmitting,
                                  onPressed: _onSubmit,
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Subtle demo credentials hint for assessment reviewers.
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm + 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surface.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: colors.divider),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: colors.secondaryAccent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Demo Account: demo.investor  /  Demo@1234',
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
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
  }
}
