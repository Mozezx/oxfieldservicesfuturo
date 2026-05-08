import 'package:flutter/material.dart';

/// Etiquetas alinhadas com o backend (`ALLOWED_WORKER_VISIBLE_LABEL_IDS`).
class ProjectLabelOption {
  const ProjectLabelOption({
    required this.id,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String id;
  final String label;
  final Color backgroundColor;
  final Color textColor;
}

const projectLabelOptions = <ProjectLabelOption>[
  ProjectLabelOption(
    id: 'active',
    label: 'Active',
    backgroundColor: Color(0xFF2E9E39),
    textColor: Colors.white,
  ),
  ProjectLabelOption(
    id: 'complete',
    label: 'Complete',
    backgroundColor: Color(0xFF294B69),
    textColor: Colors.white,
  ),
  ProjectLabelOption(
    id: 'lead',
    label: 'Lead',
    backgroundColor: Color(0xFFF2C300),
    textColor: Color(0xFF111827),
  ),
  ProjectLabelOption(
    id: 'proposal_sent',
    label: 'Proposal Sent',
    backgroundColor: Color(0xFFB620E0),
    textColor: Colors.white,
  ),
  ProjectLabelOption(
    id: 'scheduled',
    label: 'Scheduled',
    backgroundColor: Color(0xFF3B82F6),
    textColor: Colors.white,
  ),
  ProjectLabelOption(
    id: 'unqualified',
    label: 'Unqualified',
    backgroundColor: Color(0xFFE25A0C),
    textColor: Colors.white,
  ),
];

ProjectLabelOption? projectLabelById(String id) {
  for (final option in projectLabelOptions) {
    if (option.id == id) return option;
  }
  return null;
}
