import 'package:flutter/material.dart';

import '../../../organization/data/organization_model.dart';
import '../organization_dashboard.dart';

class AdminDashboard extends StatelessWidget {
  final OrganizationModel organization;

  const AdminDashboard({
    super.key,
    required this.organization,
  });

  @override
  Widget build(BuildContext context) {
    return OrganizationDashboard(
      organization: organization,
    );
  }
}
