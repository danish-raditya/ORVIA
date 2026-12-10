import 'package:flutter/material.dart';

import '../../../organization/data/organization_model.dart';
import '../organization_dashboard.dart';

class MemberDashboard extends StatelessWidget {
  final OrganizationModel organization;

  const MemberDashboard({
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
