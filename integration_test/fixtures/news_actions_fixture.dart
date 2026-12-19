import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/utils/app_share_utils.dart';
import 'package:one11_group/features/news/domain/repositories/news_bookmarks_repository.dart';

class NewsShareFixture extends AppShareUtils {
  String? text;
  int calls = 0;
  bool fail = false;
  Completer<ShareResult>? pending;
  @override
  Future<ShareResult> shareText(BuildContext context, String text) async {
    calls++;
    this.text = text;
    if (fail) throw Exception('Fixture share failed');
    return pending == null
        ? const ShareResult('fixture', ShareResultStatus.success)
        : await pending!.future;
  }
}

class NewsBookmarksFixture implements NewsBookmarksRepository {
  final saved = <String, bool>{};
  bool fail = false;
  @override
  Future<Either<Failure, bool>> isSaved(String id) async =>
      Right(saved[id] ?? false);
  @override
  Future<Either<Failure, bool>> setSaved(String id, bool value) async {
    if (fail) return const Left(CacheFailure());
    saved[id] = value;
    return Right(value);
  }
}
