import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/database_helper.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  List<Map<String, dynamic>> _leaderboard = [];
  Map<String, dynamic>? _myStats;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadLeaderboardData();
  }

  Future<void> _loadLeaderboardData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Get leaderboard from server
      final leaderboard = await ApiService.instance.getLeaderboard();

      // Get device stats
      final deviceId = ApiService.instance.deviceId;
      final myStats = await ApiService.instance.getDeviceStats(deviceId);

      // If server data not available, use local data
      if (leaderboard == null) {
        await _loadLocalStats();
      } else {
        setState(() {
          _leaderboard = leaderboard;
          _myStats = myStats;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading leaderboard: $e');
      setState(() {
        _errorMessage = 'Failed to load leaderboard. Showing local stats.';
      });
      await _loadLocalStats();
    }
  }

  Future<void> _loadLocalStats() async {
    try {
      // Calculate local stats from database
      final patrols = await DatabaseHelper.instance.getAllPatrols();

      int totalPatrols = patrols.length;
      double totalDistance = 0;
      int totalObservations = 0;

      for (var patrol in patrols) {
        totalDistance += patrol.totalDistance ?? 0;
        final obs = await DatabaseHelper.instance.getObservationsForPatrol(patrol.id!);
        totalObservations += obs.length;
      }

      setState(() {
        _myStats = {
          'device_id': ApiService.instance.deviceId,
          'patrol_count': totalPatrols,
          'total_distance': totalDistance,
          'observation_count': totalObservations,
          'rank': null,
        };
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading local stats: $e');
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load statistics';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Leaderboard'),
        backgroundColor: const Color(0xFF2196F3),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadLeaderboardData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning, color: Colors.orange),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(color: Colors.orange),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Your Stats Card
                  _buildYourStatsCard(),

                  const SizedBox(height: 24),

                  // Leaderboard Section
                  if (_leaderboard.isNotEmpty) ...[
                    Text(
                      'Top Patrollers',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ..._leaderboard.take(10).map((entry) => _buildLeaderboardCard(entry)),
                  ] else ...[
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Column(
                          children: [
                            Icon(Icons.leaderboard, size: 64, color: Colors.grey),
                            SizedBox(height: 16),
                            Text(
                              'No leaderboard data available',
                              style: TextStyle(color: Colors.grey, fontSize: 16),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Complete patrols and sync to appear on the leaderboard',
                              style: TextStyle(color: Colors.grey, fontSize: 14),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildYourStatsCard() {
    if (_myStats == null) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            colors: [Color(0xFF2196F3), Color(0xFF1976D2)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.person, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                const Text(
                  'Your Stats',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (_myStats!['rank'] != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Rank #${_myStats!['rank']}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  Icons.directions_walk,
                  '${_myStats!['patrol_count']}',
                  'Patrols',
                ),
                _buildStatItem(
                  Icons.straighten,
                  '${(_myStats!['total_distance'] as num).toStringAsFixed(1)} km',
                  'Distance',
                ),
                _buildStatItem(
                  Icons.visibility,
                  '${_myStats!['observation_count']}',
                  'Observations',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildLeaderboardCard(Map<String, dynamic> entry) {
    final rank = entry['rank'] as int;
    final isTopThree = rank <= 3;
    final deviceId = entry['device_id'] as String;
    final patrolCount = entry['patrol_count'] as int;
    final distance = (entry['total_distance'] as num).toStringAsFixed(1);
    final observations = entry['observation_count'] as int;

    // Medal emoji for top 3
    String rankDisplay;
    Color? rankColor;
    if (rank == 1) {
      rankDisplay = '🥇';
      rankColor = Colors.amber;
    } else if (rank == 2) {
      rankDisplay = '🥈';
      rankColor = Colors.grey[400];
    } else if (rank == 3) {
      rankDisplay = '🥉';
      rankColor = Colors.orange[300];
    } else {
      rankDisplay = '#$rank';
      rankColor = null;
    }

    final isMe = deviceId == ApiService.instance.deviceId;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isMe ? Colors.blue.withOpacity(0.1) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: isMe
            ? const BorderSide(color: Color(0xFF2196F3), width: 2)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Rank
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: rankColor?.withOpacity(0.2) ?? Colors.grey[200],
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  rankDisplay,
                  style: TextStyle(
                    fontSize: isTopThree ? 24 : 18,
                    fontWeight: FontWeight.bold,
                    color: rankColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Stats
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        isMe ? 'You' : 'User ${deviceId.substring(0, 8)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isMe ? const Color(0xFF2196F3) : null,
                        ),
                      ),
                      if (isMe) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.star, color: Color(0xFF2196F3), size: 16),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.directions_walk, size: 14, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        '$patrolCount patrols',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.straighten, size: 14, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        '$distance km',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Icon(Icons.visibility, size: 14, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        '$observations observations',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
