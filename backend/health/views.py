from django.core.cache import cache
from rest_framework import status, generics
# Create your views here.
from rest_framework.decorators import api_view, permission_classes
from rest_framework.response import Response
from .models import Item
from .serializers import ItemSerializer,RegisterSerializer
from django.contrib.auth.models import User
from rest_framework.permissions import IsAuthenticated, BasePermission, AllowAny


class IsStaffUser(BasePermission):
    """Allow only staff users."""
    def has_permission(self, request, view):
        return bool(request.user and request.user.is_authenticated and request.user.is_staff)


class IsAdminUser(BasePermission):
    """Allow only superuser users."""
    def has_permission(self, request, view):
        return bool(request.user and request.user.is_authenticated and request.user.is_superuser)


class RegisterView(generics.CreateAPIView):
    queryset = User.objects.all()
    serializer_class = RegisterSerializer

@api_view(['GET'])
@permission_classes([AllowAny])
def health(request):
    return Response({"status": "ok"})

@api_view(['GET', 'POST'])
@permission_classes([IsAuthenticated, IsStaffUser])
def items_list(request):
    if request.method == 'GET':
        
        cached_items = cache.get("health:items_list")
        if cached_items:
            return Response(cached_items)

        items = Item.objects.all()
        serializer = ItemSerializer(items, many=True)
        cache.set("health:items_list", serializer.data, timeout=60)
        return Response(serializer.data)
    
    elif request.method == 'POST':
        serializer = ItemSerializer(data=request.data)
        if serializer.is_valid():
            serializer.save()
            cache.delete("health:items_list")
            return Response(serializer.data, status=status.HTTP_201_CREATED)
        return Response(serializer.errors, status=400)



@api_view(['DELETE'])
@permission_classes([IsAuthenticated, IsAdminUser])
def delete_item(request, item_id):
    try:
        item = Item.objects.get(id=item_id)
        item.delete()
        return Response({"message": "Item deleted successfully"}, status=status.HTTP_204_NO_CONTENT)
    except Item.DoesNotExist:
        return Response({"error": "Item not found"}, status=status.HTTP_404_NOT_FOUND)