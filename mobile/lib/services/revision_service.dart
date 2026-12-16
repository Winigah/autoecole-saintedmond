import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'supabase_config.dart';

class RevisionDocStaff {
  final String id;
  final String titre;
  final String description;
  final String categorie;
  final String urlPdf;
  final String dateAjout;
  final String? taille;

  RevisionDocStaff({
    required this.id,
    required this.titre,
    required this.description,
    required this.categorie,
    required this.urlPdf,
    required this.dateAjout,
    this.taille,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'titre': titre,
    'description': description,
    'categorie': categorie,
    'url_pdf': urlPdf,
    'date_ajout': dateAjout,
    'taille': taille,
  };

  factory RevisionDocStaff.fromJson(Map<String, dynamic> json) => RevisionDocStaff(
    id: json['id'] ?? '',
    titre: json['titre'] ?? '',
    description: json['description'] ?? '',
    categorie: json['categorie'] ?? 'CODE',
    urlPdf: json['url_pdf'] ?? '',
    dateAjout: json['date_ajout'] ?? '',
    taille: json['taille'] ?? 'PDF',
  );
}

class RevisionServiceStaff {
  static const String _keyCachedDocs = 'staff_revision_docs_v1';

  static Map<String, String> get _headers => {
    'apikey': SupabaseConfig.anonKey,
    'Authorization': 'Bearer ${SupabaseConfig.anonKey}',
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Prefer': 'return=representation',
  };

  /// Récupère la liste des cours et fiches partagés aux élèves
  static Future<List<RevisionDocStaff>> fetchDocuments() async {
    try {
      final url = Uri.parse('${SupabaseConfig.url}/rest/v1/presences?type=eq.SUPPORT_REVISION&order=created_at.desc');
      final res = await http.get(url, headers: _headers).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        final docs = <RevisionDocStaff>[];
        for (final row in list) {
          try {
            final rawJson = row['staff_name']?.toString() ?? '{}';
            final meta = jsonDecode(rawJson) as Map<String, dynamic>;
            docs.add(RevisionDocStaff(
              id: row['id']?.toString() ?? '',
              titre: meta['titre']?.toString() ?? 'Support de Révision',
              description: meta['description']?.toString() ?? '',
              categorie: meta['categorie']?.toString() ?? 'CODE',
              urlPdf: meta['url_pdf']?.toString() ?? '',
              dateAjout: row['date']?.toString() ?? '',
              taille: meta['taille']?.toString() ?? 'PDF',
            ));
          } catch (_) {}
        }

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_keyCachedDocs, jsonEncode(docs.map((d) => d.toJson()).toList()));
        return docs;
      }
    } catch (e) {
      debugPrint('Avis chargement supports de révision: $e');
    }

    // Récupérer depuis le cache
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_keyCachedDocs);
      if (saved != null) {
        final List<dynamic> list = jsonDecode(saved);
        return list.map((j) => RevisionDocStaff.fromJson(j)).toList();
      }
    } catch (_) {}

    return [];
  }

  /// Nettoie un nom de fichier pour le stockage cloud
  static String _sanitizeFileName(String raw) {
    final cleaned = raw
        .toLowerCase()
        .replaceAll(RegExp(r'[àáâãäå]'), 'a')
        .replaceAll(RegExp(r'[èéêë]'), 'e')
        .replaceAll(RegExp(r'[ìíîï]'), 'i')
        .replaceAll(RegExp(r'[òóôõö]'), 'o')
        .replaceAll(RegExp(r'[ùúûü]'), 'u')
        .replaceAll(RegExp(r'[ç]'), 'c')
        .replaceAll(RegExp(r'[^a-z0-9._-]'), '_');
    return cleaned.endsWith('.pdf') ? cleaned : '$cleaned.pdf';
  }

  /// Téléverse un PDF depuis le téléphone vers Supabase Storage (bucket "revisions")
  /// puis publie le document pour les candidats.
  /// Retourne `null` en cas de succès, ou un message d'erreur explicite.
  static Future<String?> uploadPdfAndAddDocument({
    required Uint8List fileBytes,
    required String fileName,
    required String titre,
    required String description,
    required String categorie,
    required String taille,
  }) async {
    final safeName = _sanitizeFileName(fileName);
    final storagePath = 'cours_${DateTime.now().millisecondsSinceEpoch}_$safeName';
    final uploadUrl = Uri.parse('${SupabaseConfig.url}/storage/v1/object/revisions/$storagePath');

    try {
      final uploadRes = await http.post(
        uploadUrl,
        headers: {
          'apikey': SupabaseConfig.anonKey,
          'Authorization': 'Bearer ${SupabaseConfig.anonKey}',
          'Content-Type': 'application/pdf',
          'x-upsert': 'true',
        },
        body: fileBytes,
      ).timeout(const Duration(seconds: 45));

      if (uploadRes.statusCode != 200 && uploadRes.statusCode != 201) {
        debugPrint('Erreur upload Storage (${uploadRes.statusCode}): ${uploadRes.body}');
        if (uploadRes.statusCode == 404 || uploadRes.body.contains('Bucket not found')) {
          return 'Le dossier cloud "revisions" n\'est pas encore créé dans Supabase Storage.';
        }
        return 'Échec de l\'envoi du fichier PDF (${uploadRes.statusCode}).';
      }

      final publicUrl = '${SupabaseConfig.url}/storage/v1/object/public/revisions/$storagePath';
      final ok = await addDocument(
        titre: titre,
        description: description,
        categorie: categorie,
        urlPdf: publicUrl,
        taille: taille,
      );

      return ok ? null : 'Fichier envoyé, mais erreur lors de la publication.';
    } catch (e) {
      debugPrint('Exception upload PDF: $e');
      return 'Connexion impossible lors de l\'envoi du fichier.';
    }
  }

  /// Ajoute un nouveau cours / support PDF visible instantanément par les élèves
  static Future<bool> addDocument({
    required String titre,
    required String description,
    required String categorie,
    required String urlPdf,
    String? taille,
  }) async {
    final docId = 'doc_${DateTime.now().millisecondsSinceEpoch}';
    final now = DateTime.now();
    final dateStr = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    final meta = {
      'titre': titre.trim(),
      'description': description.trim(),
      'categorie': categorie.toUpperCase().trim(),
      'url_pdf': urlPdf.trim(),
      'taille': (taille != null && taille.trim().isNotEmpty) ? taille.trim() : 'PDF',
    };

    final payload = {
      'id': docId,
      'date': dateStr,
      'candidat_id': 'ALL',
      'staff_name': jsonEncode(meta),
      'type': 'SUPPORT_REVISION',
      'present': true,
    };

    try {
      final url = Uri.parse('${SupabaseConfig.url}/rest/v1/presences');
      final res = await http.post(
        url,
        headers: _headers,
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 8));

      return res.statusCode == 201 || res.statusCode == 200;
    } catch (e) {
      debugPrint('Erreur ajout support: $e');
      return false;
    }
  }

  /// Supprime un document de révision (et le fichier PDF associé s'il est hébergé sur Supabase Storage)
  static Future<bool> deleteDocument(String id, {String? urlPdf}) async {
    try {
      final safeId = Uri.encodeComponent(id);
      final url = Uri.parse('${SupabaseConfig.url}/rest/v1/presences?id=eq.$safeId');
      final res = await http.delete(url, headers: _headers).timeout(const Duration(seconds: 8));
      final deletedRow = res.statusCode == 200 || res.statusCode == 204;

      if (deletedRow && urlPdf != null && urlPdf.contains('/storage/v1/object/public/revisions/')) {
        try {
          final filePath = urlPdf.split('/storage/v1/object/public/revisions/').last;
          if (filePath.isNotEmpty) {
            final storageUrl = Uri.parse('${SupabaseConfig.url}/storage/v1/object/revisions/$filePath');
            await http.delete(storageUrl, headers: _headers).timeout(const Duration(seconds: 6));
          }
        } catch (_) {}
      }
      return deletedRow;
    } catch (e) {
      debugPrint('Erreur suppression support: $e');
      return false;
    }
  }
}
