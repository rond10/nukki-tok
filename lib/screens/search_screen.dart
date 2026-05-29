import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/models/video.dart';
import 'package:nukkitok/providers/video_providers.dart';
import 'package:nukkitok/screens/video_watch_screen.dart';
import 'package:nukkitok/services/analytics_service.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final query = _controller.text.trim();
    if (query.isNotEmpty) {
      AnalyticsService.logSearch(queryLength: query.length.toString());
    }
    ref.read(searchProvider.notifier).search(_controller.text);
  }

  void _openVideo(Video video) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VideoWatchScreen(video: video),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(searchProvider);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          focusNode: _focusNode,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          decoration: const InputDecoration(
            hintText: 'タイトル・女優名で検索',
            hintStyle: TextStyle(color: AppTheme.textSecondary),
            border: InputBorder.none,
          ),
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _submit(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: _submit,
          ),
        ],
      ),
      body: _buildBody(searchState),
    );
  }

  Widget _buildBody(SearchState searchState) {
    if (searchState.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    if (searchState.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            searchState.error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
        ),
      );
    }

    if (searchState.query.isEmpty) {
      return const Center(
        child: Text(
          'キーワードを入力して検索',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    if (searchState.results.isEmpty) {
      return Center(
        child: Text(
          '「${searchState.query}」の結果はありません',
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return ListView.separated(
      itemCount: searchState.results.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final video = searchState.results[index];
        return ListTile(
          leading: _Thumbnail(url: video.thumbnailUrl),
          title: Text(
            video.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            video.actressNames.join(' / '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: video.isNew
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'NEW',
                    style: TextStyle(color: Colors.white, fontSize: 10),
                  ),
                )
              : null,
          onTap: () => _openVideo(video),
        );
      },
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return const SizedBox(
        width: 56,
        height: 56,
        child: Icon(Icons.movie, color: AppTheme.primary),
      );
    }

    return Image.network(
      url,
      width: 56,
      height: 56,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.movie, color: AppTheme.primary),
    );
  }
}
