# Smart Teacher Matching Algorithm

This document outlines the scoring and matching algorithm utilized in the Eklavya Home Tuition Platform to automatically rank and suggest the best teachers for any given tuition lead.

## Overview
The matching algorithm rank-orders teachers based on geographical proximity, subject capability, class matching, experience, current workload (to prevent burnout/over-allocation), and verification status.

## Scoring Criteria

| Match Type | Score Adjustment | Description |
| :--- | :--- | :--- |
| **Area Proximity** | **+1000** | Assigned if the teacher's selected areas of operation include the lead's location area. Geography is weighted highest to prioritize local travel convenience. |
| **Subject Match** | **+100** per subject | For each subject required in the lead that the teacher is registered to teach. |
| **Class/Grade Match** | **+50** | Assigned if the teacher's registered teaching classes include the target class of the student. |
| **Professional Experience** | **+1** per year | Adds 1 point per year of experience listed in the teacher's profile. |
| **Active Workload Penalty** | **-5** per active lead | Deducts 5 points for every active tuition lead currently assigned to the teacher (leads where status is not `converted` or `closed`). |
| **Verification Bonus** | **+100** | Assigned if the teacher is fully `Verified` by the administrator. |

## Filtering Rules
- **Rejected Teachers**: Any teacher whose profile `verificationStatus` is set to `Rejected` is automatically filtered out and will not be displayed in matching suggestions.
- **Limit Constraints**: A maximum of 10 teachers can be assigned to a single lead to maintain lead value and quality of matchmaking. Duplicate assignments are transactionally blocked.

## Scoring Example
Suppose a Parent posts a lead with the following criteria:
- **Area**: Vijay Nagar
- **Class**: 10th
- **Subjects**: Mathematics, Science

Teacher A's Profile:
- **Selected Areas**: Vijay Nagar (+1000)
- **Subjects**: Mathematics, Physics (+100 for Math match)
- **Classes**: 9th, 10th (+50 for 10th class match)
- **Experience**: 5 years (+5)
- **Active Assigned Leads**: 1 active lead (-5)
- **Verification Status**: Verified (+100)

**Teacher A Match Score**: `1000 + 100 + 50 + 5 - 5 + 100 = 1250`
