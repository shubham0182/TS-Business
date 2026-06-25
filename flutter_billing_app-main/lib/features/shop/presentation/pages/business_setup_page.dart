import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/routes/app_routes.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/input_label.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../domain/entities/shop.dart';
import '../bloc/shop_bloc.dart';

class BusinessSetupPage extends StatefulWidget {
  const BusinessSetupPage({super.key});

  @override
  State<BusinessSetupPage> createState() => _BusinessSetupPageState();
}

class _BusinessSetupPageState extends State<BusinessSetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _address1Controller = TextEditingController();
  final _phoneController = TextEditingController();
  final _upiController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _address1Controller.dispose();
    _phoneController.dispose();
    _upiController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final shop = Shop(
        name: _nameController.text.trim(),
        addressLine1: _address1Controller.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        upiId: _upiController.text.trim(),
      );
      context.read<ShopBloc>().add(UpdateShopEvent(shop));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Scaffold(
      body: BlocConsumer<ShopBloc, ShopState>(
        listener: (context, state) {
          if (state is ShopOperationSuccess) {
            authNotifier.markSetupComplete();
            context.go('/');
          } else if (state is ShopError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: Theme.of(context).colorScheme.error),
            );
          }
        },
        builder: (context, state) {
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ResponsiveContainer(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 40),
                      Icon(Icons.storefront, size: 64, color: primary),
                      const SizedBox(height: 20),
                      Text(
                        'Set Up Your Business',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Fill in your business details to get started',
                        style: TextStyle(
                          fontSize: 14,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 36),
                      const InputLabel(text: 'Business Name'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          hintText: 'e.g. QuickMart Superstore',
                          prefixIcon: Icon(Icons.business),
                        ),
                        textCapitalization: TextCapitalization.words,
                        validator: AppValidators.required('Business name is required'),
                      ),
                      const SizedBox(height: 20),
                      const InputLabel(text: 'Address'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _address1Controller,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Samrajpet, Mecheri',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        textCapitalization: TextCapitalization.words,
                        validator: AppValidators.required('Address is required'),
                      ),
                      const SizedBox(height: 20),
                      const InputLabel(text: 'Phone Number'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _phoneController,
                        decoration: const InputDecoration(
                          hintText: 'e.g. +91 7010674588',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        keyboardType: TextInputType.phone,
                        validator: AppValidators.required('Phone number is required'),
                      ),
                      const SizedBox(height: 20),
                      const InputLabel(text: 'UPI ID (Optional)'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _upiController,
                        decoration: const InputDecoration(
                          hintText: 'e.g. business@upi',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                      ),
                      const SizedBox(height: 40),
                      PrimaryButton(
                        onPressed: state is ShopLoading ? null : _submit,
                        icon: Icons.arrow_forward,
                        label: state is ShopLoading ? 'Saving...' : 'Get Started',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
