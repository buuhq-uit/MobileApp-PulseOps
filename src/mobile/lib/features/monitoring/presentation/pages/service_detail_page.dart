import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/monitoring_bloc.dart';
import '../bloc/monitoring_event.dart';
import '../bloc/monitoring_state.dart';
import '../../domain/entities/system_entity.dart';
import '../../domain/entities/service_entity.dart';
import '../../domain/entities/anomaly_entity.dart';

class ServiceDetailPage extends StatelessWidget {
  final ServiceEntity service;
  final SystemEntity system;

  const ServiceDetailPage({
    super.key,
    required this.service,
    required this.system,
  });

  Color _getStatusColor(String status, ThemeData theme) {
    switch (status.toUpperCase()) {
      case 'RUNNING':
        return const Color(0xFF10B981);
      case 'DOWN':
        return theme.colorScheme.error;
      case 'MAINTENANCE':
        return Colors.amber;
      default:
        return Colors.grey;
    }
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toUpperCase()) {
      case 'CRITICAL':
        return Colors.redAccent;
      case 'WARNING':
        return Colors.amber;
      case 'INFO':
        return Colors.lightBlue;
      default:
        return const Color(0xFF10B981);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () {
            // Load system services again when going back to keep state consistent
            context.read<MonitoringBloc>().add(LoadSystemServices(system));
            Navigator.of(context).pop();
          },
        ),
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background ambient lights
          Positioned(
            top: -150,
            left: -150,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.secondary.withOpacity(0.08),
                    blurRadius: 150,
                    spreadRadius: 50,
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: BlocBuilder<MonitoringBloc, MonitoringState>(
              builder: (context, state) {
                List<AnomalyEntity> anomalies = [];
                if (state is SystemsLoaded) {
                  anomalies = state.anomalies;
                } else if (state is SystemServicesLoaded) {
                  anomalies = state.anomalies;
                }

                // Lookup anomaly for this service
                final anomaly = anomalies.firstWhere(
                  (a) => a.serviceId == service.id,
                  orElse: () => AnomalyEntity(
                    serviceId: service.id,
                    serviceName: service.name,
                    serviceKey: service.serviceKey,
                    systemId: system.id,
                    systemName: system.name,
                    systemDomain: system.domain,
                    score: 0.0,
                    severity: 'NONE',
                    reason: 'No anomalies evaluated yet.',
                    evaluatedAt: DateTime.now(),
                  ),
                );

                final statusColor = _getStatusColor(service.status, theme);
                final severityColor = _getSeverityColor(anomaly.severity);

                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Service Title Header
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  service.name,
                                  style: theme.textTheme.headlineMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(
                                      service.version,
                                      style: TextStyle(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '•  ${service.serviceType}',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: statusColor.withOpacity(0.2)),
                            ),
                            child: Text(
                              service.status,
                              style: TextStyle(
                                color: statusColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        service.description,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.8),
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Anomaly Score Panel
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: severityColor.withOpacity(0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Anomaly Evaluation',
                                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: severityColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    anomaly.severity,
                                    style: TextStyle(
                                      color: severityColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    SizedBox(
                                      width: 70,
                                      height: 70,
                                      child: CircularProgressIndicator(
                                        value: anomaly.score,
                                        strokeWidth: 8,
                                        backgroundColor: Colors.white10,
                                        valueColor: AlwaysStoppedAnimation<Color>(severityColor),
                                      ),
                                    ),
                                    Text(
                                      '${(anomaly.score * 100).toInt()}%',
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: Text(
                                    anomaly.reason.isNotEmpty ? anomaly.reason : 'No anomalies detected.',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurface.withOpacity(0.8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Incident Tracking Panel
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withOpacity(0.05)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Incident Tracking',
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Issue Status:', style: TextStyle(color: Colors.grey)),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: (service.issueStatus == 'OPEN' || service.issueStatus == 'IN_PROGRESS'
                                            ? Colors.orangeAccent
                                            : (service.issueStatus == 'RESOLVED' ? const Color(0xFF10B981) : Colors.grey))
                                        .withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    service.issueStatus,
                                    style: TextStyle(
                                      color: service.issueStatus == 'OPEN' || service.issueStatus == 'IN_PROGRESS'
                                          ? Colors.orangeAccent
                                          : (service.issueStatus == 'RESOLVED' ? const Color(0xFF10B981) : Colors.grey),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Assignee (Handled By):', style: TextStyle(color: Colors.grey)),
                                Text(
                                  service.handledBy.isNotEmpty ? service.handledBy : 'Unassigned',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: service.handledBy.isNotEmpty ? theme.colorScheme.primary : Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                            if (service.issueNote.isNotEmpty) ...[
                              const Divider(height: 24),
                              const Text('Latest Activity Note:', style: TextStyle(color: Colors.grey)),
                              const SizedBox(height: 6),
                              Text(
                                service.issueNote,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface.withOpacity(0.8),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Dependencies List
                      if (service.dependencies.isNotEmpty) ...[
                        Text(
                          'Downstream Dependencies (${service.dependencies.length})',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        ...service.dependencies.map((dep) {
                          final depColor = _getStatusColor(dep.status, theme);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white.withOpacity(0.03)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dep.name,
                                      style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      dep.serviceType,
                                      style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: depColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    dep.status,
                                    style: TextStyle(
                                      color: depColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                      const SizedBox(height: 40),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
