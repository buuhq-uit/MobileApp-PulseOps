import '../../domain/entities/service_entity.dart';

class DependencyInfoModel extends DependencyInfo {
  const DependencyInfoModel({
    required super.id,
    required super.serviceKey,
    required super.name,
    required super.serviceType,
    required super.status,
  });

  factory DependencyInfoModel.fromJson(Map<String, dynamic> json) {
    return DependencyInfoModel(
      id: json['id'] as int,
      serviceKey: json['serviceKey'] as String? ?? '',
      name: json['name'] as String? ?? '',
      serviceType: json['serviceType'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'serviceKey': serviceKey,
      'name': name,
      'serviceType': serviceType,
      'status': status,
    };
  }
}

class ServiceModel extends ServiceEntity {
  const ServiceModel({
    required super.id,
    required super.serviceKey,
    required super.name,
    required super.version,
    required super.description,
    required super.serviceType,
    required super.sourceRepo,
    required super.ownerUsername,
    required super.status,
    required super.issueStatus,
    required super.handledBy,
    required super.issueNote,
    required List<DependencyInfoModel> super.dependencies,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    return ServiceModel(
      id: json['id'] as int,
      serviceKey: json['serviceKey'] as String? ?? '',
      name: json['name'] as String? ?? '',
      version: json['version'] as String? ?? '',
      description: json['description'] as String? ?? '',
      serviceType: json['serviceType'] as String? ?? '',
      sourceRepo: json['sourceRepo'] as String? ?? '',
      ownerUsername: json['ownerUsername'] as String? ?? '',
      status: json['status'] as String? ?? '',
      issueStatus: json['issueStatus'] as String? ?? 'NONE',
      handledBy: json['handledBy'] as String? ?? '',
      issueNote: json['issueNote'] as String? ?? '',
      dependencies: (json['dependencies'] as List<dynamic>?)
              ?.map((e) => DependencyInfoModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'serviceKey': serviceKey,
      'name': name,
      'version': version,
      'description': description,
      'serviceType': serviceType,
      'sourceRepo': sourceRepo,
      'ownerUsername': ownerUsername,
      'status': status,
      'issueStatus': issueStatus,
      'handledBy': handledBy,
      'issueNote': issueNote,
      'dependencies': dependencies.map((e) => (e as DependencyInfoModel).toJson()).toList(),
    };
  }
}
