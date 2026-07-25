import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/monitoring_bloc.dart';
import '../bloc/monitoring_event.dart';
import '../bloc/monitoring_state.dart';
import '../../domain/entities/system_entity.dart';
import '../../domain/entities/anomaly_entity.dart';
import 'service_detail_page.dart';

class SystemDetailPage extends StatefulWidget {
  final SystemEntity system;
  final int? highlightServiceId;

  const SystemDetailPage({
    super.key,
    required this.system,
    this.highlightServiceId,
  });

  @override
  State<SystemDetailPage> createState() => _SystemDetailPageState();
}

class _SystemDetailPageState extends State<SystemDetailPage> {
  bool _hasHighlighted = false;
  int? _highlightedServiceId;
  final Map<int, GlobalKey> _serviceKeys = {};

  @override
  void initState() {
    super.initState();
    context.read<MonitoringBloc>().add(LoadSystemServices(widget.system));
  }

  void _handleHighlight() {
    if (_hasHighlighted || widget.highlightServiceId == null) return;
    _hasHighlighted = true;

    final serviceId = widget.highlightServiceId!;
    final key = _serviceKeys[serviceId];
    if (key != null && key.currentContext != null) {
      Scrollable.ensureVisible(
        key.currentContext!,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );

      setState(() {
        _highlightedServiceId = serviceId;
      });

      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() {
            _highlightedServiceId = null;
          });
        }
      });

      _showQuickActions(serviceId);
    }
  }

  void _showQuickActions(int serviceId) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'INCIDENT QUICK ACTIONS',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose a response action for this service.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  context.read<MonitoringBloc>().add(EvaluateAllAnomaliesEvent());
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Triggering system anomaly evaluation recheck...'),
                    ),
                  );
                },
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Run System Recheck'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Maintenance Mode activated locally. Alerts silenced.'),
                    ),
                  );
                },
                icon: const Icon(Icons.build_circle_outlined),
                label: const Text('Activate Local Maintenance Mode'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.amber,
                  side: const BorderSide(color: Colors.amber),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Dismiss',
                  style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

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

  Widget _buildIssueStatusBadge(String status, ThemeData theme) {
    Color badgeColor;
    switch (status.toUpperCase()) {
      case 'OPEN':
        badgeColor = theme.colorScheme.error;
        break;
      case 'IN_PROGRESS':
        badgeColor = Colors.orangeAccent;
        break;
      case 'RESOLVED':
        badgeColor = const Color(0xFF10B981);
        break;
      default:
        badgeColor = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: badgeColor.withOpacity(0.2)),
      ),
      child: Text(
        'ISSUE: $status',
        style: TextStyle(
          color: badgeColor,
          fontWeight: FontWeight.bold,
          fontSize: 8,
        ),
      ),
    );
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
            // Reload systems when going back to dashboard to ensure status updates are reflected
            context.read<MonitoringBloc>().add(LoadSystems());
            Navigator.of(context).pop();
          },
        ),
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background ambient lights
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    blurRadius: 120,
                    spreadRadius: 30,
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: BlocConsumer<MonitoringBloc, MonitoringState>(
              listener: (context, state) {
                if (state is SystemServicesLoaded) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _handleHighlight();
                  });
                }
              },
              builder: (context, state) {
                if (state is MonitoringLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is MonitoringFailure) {
                  return Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
                          const SizedBox(height: 16),
                          Text(state.errorMessage, textAlign: TextAlign.center),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: () {
                              context.read<MonitoringBloc>().add(LoadSystemServices(widget.system));
                            },
                            child: const Text('Retry'),
                          )
                        ],
                      ),
                    ),
                  );
                }

                if (state is SystemServicesLoaded) {
                  final system = state.system;
                  final services = state.services;
                  final anomalies = state.anomalies;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // System Title Block
                        Text(
                          system.name,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          system.domain,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          system.description,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.7),
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Section Title
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Services (${services.length})',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Services List
                        Expanded(
                          child: ListView.builder(
                            physics: const BouncingScrollPhysics(),
                            itemCount: services.length,
                            itemBuilder: (context, index) {
                              final service = services[index];
                              final statusColor = _getStatusColor(service.status, theme);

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
                                  reason: '',
                                  evaluatedAt: DateTime.now(),
                                ),
                              );

                              final hasAnomaly = anomaly.severity != 'NONE';
                              final severityColor = _getSeverityColor(anomaly.severity);
                              final isHighlighted = service.id == _highlightedServiceId;
                              final cardKey = _serviceKeys.putIfAbsent(service.id, () => GlobalKey());

                              return Container(
                                key: cardKey,
                                margin: const EdgeInsets.only(bottom: 14),
                                decoration: BoxDecoration(
                                  color: isHighlighted
                                      ? severityColor.withOpacity(0.2)
                                      : theme.colorScheme.surface.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isHighlighted
                                        ? severityColor
                                        : (hasAnomaly ? severityColor.withOpacity(0.3) : Colors.white.withOpacity(0.05)),
                                    width: isHighlighted ? 2.0 : 1.0,
                                  ),
                                  boxShadow: isHighlighted ? [
                                    BoxShadow(
                                      color: severityColor.withOpacity(0.3),
                                      blurRadius: 12,
                                      spreadRadius: 2,
                                    )
                                  ] : null,
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ServiceDetailPage(
                                          service: service,
                                          system: system,
                                        ),
                                      ),
                                    );
                                  },
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          service.name,
                                          style: theme.textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (hasAnomaly) ...[
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: severityColor.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(4),
                                            border: Border.all(color: severityColor.withOpacity(0.2)),
                                          ),
                                          child: Text(
                                            'ANOMALY: ${anomaly.severity}',
                                            style: TextStyle(
                                              color: severityColor,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 8,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                      ],
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: statusColor.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: statusColor.withOpacity(0.2)),
                                        ),
                                        child: Text(
                                          service.status,
                                          style: TextStyle(
                                            color: statusColor,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 6),
                                      Text(
                                        service.description,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          _buildIssueStatusBadge(service.issueStatus, theme),
                                          const SizedBox(width: 8),
                                          Text(
                                            service.handledBy.isNotEmpty
                                                ? 'Assignee: ${service.handledBy}'
                                                : 'Assignee: None',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: theme.colorScheme.onSurface.withOpacity(0.5),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (hasAnomaly) ...[
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Icon(Icons.warning_amber_rounded, color: severityColor, size: 14),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                anomaly.reason,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: severityColor,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ),
                                          ],
                                        )
                                      ]
                                    ],
                                  ),
                                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }
}
