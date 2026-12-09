import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/cloud_data_store.dart';
import '../models/sync_conflict.dart';

/// Menampilkan log konflik tulis yang diselesaikan otomatis oleh
/// [FirebaseCloudService.saveTask].
class SyncConflictScreen extends StatelessWidget {
  final CloudDataStore cloudStore;

  const SyncConflictScreen({super.key, required this.cloudStore});

  @override
  Widget build(BuildContext context) {
    const primaryPurple = Color(0xFF6D28D9);

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Konflik Sinkronisasi')),
      body: ValueListenableBuilder<List<SyncConflict>>(
        valueListenable: cloudStore.conflictsNotifier,
        builder: (context, conflicts, _) {
          if (conflicts.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_outlined,
                        size: 54, color: Color(0xFF059669)),
                    SizedBox(height: 12),
                    Text(
                      'Belum ada konflik tulis',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E1B4B),
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Konflik muncul ketika dua perangkat mengubah task yang '
                      'sama dari revisi yang berbeda. Resolusi otomatis akan '
                      'dicatat di halaman ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: conflicts.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF5FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFDDD6FE)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.merge_type_rounded,
                          size: 20, color: primaryPurple),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Setiap entri mencatat revisi lokal, revisi server, '
                          'field yang bertabrakan, dan aturan penggabungan '
                          'yang dipakai.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF4C1D95),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              final conflict = conflicts[index - 1];
              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFFE9D5FF)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.sync_problem_rounded,
                              size: 18, color: Color(0xFFD97706)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              conflict.taskTitle.isEmpty
                                  ? conflict.taskId
                                  : conflict.taskTitle,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E1B4B),
                              ),
                            ),
                          ),
                          Text(
                            DateFormat('dd MMM yyyy, HH:mm')
                                .format(conflict.createdAt),
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFF9CA3AF),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Revisi lokal ${conflict.localRevision} · '
                        'revisi server ${conflict.remoteRevision} · '
                        'hasil revisi ${conflict.resolvedRevision}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      if (conflict.fields.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: conflict.fields
                              .map(
                                (field) => Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    field,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF92400E),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                      if (conflict.resolution.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          conflict.resolution,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF4B5563),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
