import { useQuery } from '@tanstack/react-query';
import axios from 'axios';
import { toast } from 'react-hot-toast';

const useDeviceAnalytics = (filter, handle) => {
  return useQuery({
    queryKey: ['device-analytics', handle, filter],
    queryFn: async () => {
      const response = await axios.get(
        `/api/analytics/views/device?handle=${handle}&filter=${filter}`
      );
      return response.data;
    },
    enabled: !!handle,
    staleTime: 30 * 1000,
    refetchOnWindowFocus: false,
    keepPreviousData: true,
    onError: () => {
      toast.error('An error occurred');
    },
    // refetchInterval: 2000,
  });
};

export default useDeviceAnalytics;
